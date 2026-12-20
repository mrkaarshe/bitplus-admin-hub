package api

import (
	"fmt"
	"html"
	"log"

	"github.com/gin-gonic/gin"

	"bitplus/internal/models"
	"bitplus/internal/store"
)

// ---- public ----

func (s *Server) publicConfig(c *gin.Context) {
	cfg, err := s.store.GetConfig(c)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, cfg.Public())
}

func (s *Server) listRates(c *gin.Context) {
	rates, err := s.store.ListRates(c)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, rates)
}

func (s *Server) listGateways(c *gin.Context) {
	gws, err := s.store.ListGateways(c, false)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, gws)
}

// ---- profile ----

func (s *Server) me(c *gin.Context) { ok(c, currentUser(c)) }

func (s *Server) updateMe(c *gin.Context) {
	var in store.ProfileUpdate
	if !bind(c, &in) {
		return
	}
	u, err := s.store.UpdateProfile(c, currentUser(c).ID, in)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, u)
}

func (s *Server) updateFCMToken(c *gin.Context) {
	var in struct {
		Token string `json:"token"`
	}
	if !bind(c, &in) {
		return
	}
	if err := s.store.SetFCMToken(c, currentUser(c).ID, in.Token); err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"message": "FCM token updated successfully."})
}

// ---- exchange transactions ----

func (s *Server) myTransactions(c *gin.Context) {
	list, total, err := s.store.UserTransactions(c, currentUser(c).ID)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"transactions": list, "total_exchanged": total})
}

func (s *Server) createTransaction(c *gin.Context) {
	var in store.NewTransaction
	if !bind(c, &in) {
		return
	}
	t, err := s.store.CreateTransaction(c, currentUser(c), in)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, t)
}

func (s *Server) getTransaction(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	u := currentUser(c)
	t, err := s.store.GetTransaction(c, id, u)
	if err != nil {
		fail(c, err)
		return
	}
	history, err := s.store.TransactionHistory(c, id)
	if err != nil {
		fail(c, err)
		return
	}
	payments, err := s.store.PaymentsFor(c, id)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{
		"transaction": t, "history": history, "allowed_statuses": store.AllowedTransitions(t, u),
		"payments": payments, "can_request_payment": s.cfg.WaafiEnabled && s.store.CanRequestPayment(c, t),
	})
}

func (s *Server) changeStatus(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	var in store.StatusChange
	if !bind(c, &in) {
		return
	}
	u := currentUser(c)
	res, err := s.store.ChangeStatus(c, id, u, in)
	if err != nil {
		fail(c, err)
		return
	}
	s.afterStatusChange(res)
	ok(c, gin.H{"transaction": res.Transaction, "allowed_statuses": store.AllowedTransitions(res.Transaction, u)})
}

// afterStatusChange delivers the side effects of a committed status change:
// a push to the customer and, when a payment needs verifying, an e-mail to staff.
// The context is detached from the request because this is best effort.
func (s *Server) afterStatusChange(res store.StatusResult) {
	t := res.Transaction
	if n := res.Notification; n != nil {
		if u, err := s.store.UserByID(bg, t.UserID); err != nil {
			log.Printf("api: load user for push: %v", err)
		} else {
			s.notify.Push(u.FCMToken, n.Title, n.Body)
		}
	}
	if t.ExchangeStatus != models.StatusPaymentVerification {
		return
	}
	cfg, err := s.store.GetConfig(bg)
	if err != nil {
		log.Printf("api: load config for e-mail: %v", err)
		return
	}
	e := html.EscapeString
	sender := t.FullName
	if sender == "" {
		sender = t.Number
	}
	subject := fmt.Sprintf("🔔 Verify Payment – %s sent %s %s", sender, t.Amount.StringFixed(2), t.FromExchange)
	body := fmt.Sprintf(`<h3>🚀 New Exchange Confirmation Request</h3>
<p><strong>Transaction:</strong> %s</p>
<p><strong>User Info:</strong> %s - %s</p>
<p><strong>From Where:</strong> %s (%s, %s)</p>
<p><strong>Where We Send:</strong> %s (%s, %s)</p>
<p><strong>Amount Sent:</strong> %s %s</p>
<p><strong>Service Fee:</strong> %s %s</p>
<p><strong>Net Amount to Deliver:</strong> %s %s</p>
<hr>
<p>Please verify the payment to continue processing the exchange.</p>
<p style="color: gray; font-size: 12px;">This is an automated notification from BitPlus Exchange System.</p>`,
		e(t.Code), e(t.FullName), e(t.Number),
		e(t.FromName), e(t.FromNumber), e(t.FromNetwork),
		e(t.ToName), e(t.ToNumber), e(t.ToNetwork),
		t.Amount.StringFixed(2), e(t.FromExchange),
		t.ServiceFee.StringFixed(2), e(t.FromExchange),
		t.Balance.StringFixed(2), e(t.ToExchange))
	s.notify.Email(cfg.NotificationEmail, subject, body)
}

// ---- notifications ----

func (s *Server) listNotifications(c *gin.Context) {
	list, err := s.store.ListNotifications(c, currentUser(c).ID)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, list)
}

// markNotificationsSeen handles both /notifications/seen (all) and
// /notifications/:id/seen (one).
func (s *Server) markNotificationsSeen(c *gin.Context) {
	var id int64
	if c.Param("id") != "" {
		var valid bool
		if id, valid = idParam(c); !valid {
			return
		}
	}
	if err := s.store.MarkNotificationsSeen(c, currentUser(c).ID, id); err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"message": "Notifications marked as seen."})
}
