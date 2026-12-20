// Package notify delivers e-mail (SMTP) and push notifications (Firebase
// Cloud Messaging HTTP v1). Both are optional: when not configured the
// message is only logged. Sends run in the background and never fail a request.
package notify

import (
	"bytes"
	"context"
	"encoding/json"
	"fmt"
	"io"
	"log"
	"net/http"
	"net/smtp"
	"os"
	"strings"
	"time"

	"golang.org/x/oauth2"
	"golang.org/x/oauth2/google"

	"bitplus/internal/config"
)

type Notifier struct {
	smtpAddr, smtpHost, smtpUser, smtpPass, smtpFrom string

	fcmURL    string
	fcmTokens oauth2.TokenSource
	http      *http.Client
}

func New(cfg config.Config) *Notifier {
	n := &Notifier{http: &http.Client{Timeout: 15 * time.Second}}
	if cfg.SMTPHost != "" {
		n.smtpHost, n.smtpAddr = cfg.SMTPHost, cfg.SMTPHost+":"+cfg.SMTPPort
		n.smtpUser, n.smtpPass, n.smtpFrom = cfg.SMTPUser, cfg.SMTPPass, cfg.SMTPFrom
		if n.smtpFrom == "" {
			n.smtpFrom = cfg.SMTPUser
		}
	} else {
		log.Print("notify: SMTP_HOST not set, e-mails will only be logged")
	}
	if cfg.FirebaseCredentialsFile != "" {
		if err := n.initFCM(cfg.FirebaseCredentialsFile); err != nil {
			log.Printf("notify: push disabled: %v", err)
		}
	} else {
		log.Print("notify: FIREBASE_CREDENTIALS_FILE not set, push notifications will only be logged")
	}
	return n
}

func (n *Notifier) initFCM(path string) error {
	data, err := os.ReadFile(path)
	if err != nil {
		return err
	}
	var sa struct {
		ProjectID string `json:"project_id"`
	}
	if err := json.Unmarshal(data, &sa); err != nil || sa.ProjectID == "" {
		return fmt.Errorf("%s is not a service account file with a project_id", path)
	}
	creds, err := google.CredentialsFromJSON(context.Background(), data, "https://www.googleapis.com/auth/firebase.messaging")
	if err != nil {
		return err
	}
	n.fcmTokens = creds.TokenSource
	n.fcmURL = "https://fcm.googleapis.com/v1/projects/" + sa.ProjectID + "/messages:send"
	return nil
}

// Email sends an HTML e-mail in the background.
func (n *Notifier) Email(to, subject, html string) {
	if to == "" {
		return
	}
	if n.smtpAddr == "" {
		log.Printf("notify: (email not configured) to=%s subject=%q", to, subject)
		return
	}
	// Subject carries customer-supplied text: strip line breaks so it cannot
	// inject extra mail headers.
	oneLine := strings.NewReplacer("\r", " ", "\n", " ")
	to, subject = oneLine.Replace(to), oneLine.Replace(subject)
	go func() {
		msg := fmt.Sprintf("From: %s\r\nTo: %s\r\nSubject: %s\r\nMIME-Version: 1.0\r\nContent-Type: text/html; charset=UTF-8\r\n\r\n%s",
			n.smtpFrom, to, subject, html)
		var auth smtp.Auth
		if n.smtpUser != "" {
			auth = smtp.PlainAuth("", n.smtpUser, n.smtpPass, n.smtpHost)
		}
		if err := smtp.SendMail(n.smtpAddr, auth, n.smtpFrom, []string{to}, []byte(msg)); err != nil {
			log.Printf("notify: email to %s failed: %v", to, err)
		}
	}()
}

// Push sends an FCM notification to one device token in the background.
func (n *Notifier) Push(token, title, body string) {
	if token == "" {
		return
	}
	if n.fcmTokens == nil {
		log.Printf("notify: (push not configured) title=%q body=%q", title, body)
		return
	}
	go func() {
		if err := n.push(token, title, body); err != nil {
			log.Printf("notify: push failed: %v", err)
		}
	}()
}

func (n *Notifier) push(token, title, body string) error {
	payload, _ := json.Marshal(map[string]any{
		"message": map[string]any{
			"token":        token,
			"notification": map[string]string{"title": title, "body": body},
		},
	})
	tok, err := n.fcmTokens.Token()
	if err != nil {
		return err
	}
	req, err := http.NewRequest(http.MethodPost, n.fcmURL, bytes.NewReader(payload))
	if err != nil {
		return err
	}
	req.Header.Set("Authorization", "Bearer "+tok.AccessToken)
	req.Header.Set("Content-Type", "application/json")
	resp, err := n.http.Do(req)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.StatusCode != http.StatusOK {
		b, _ := io.ReadAll(io.LimitReader(resp.Body, 512))
		return fmt.Errorf("FCM returned %s: %s", resp.Status, b)
	}
	return nil
}
