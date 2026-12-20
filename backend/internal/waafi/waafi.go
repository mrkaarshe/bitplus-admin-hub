// Package waafi is a client for WaafiPay's direct API (https://docs.waafipay.com/purchase-api).
// API_PURCHASE sends a payment prompt to the customer's mobile wallet (EVC Plus,
// ZAAD, SAHAL); the customer approves it with their PIN.
package waafi

import (
	"bytes"
	"context"
	"crypto/rand"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"net/http"
	"strings"
	"time"
)

const (
	ProductionURL = "https://api.waafipay.net/asm"
	SandboxURL    = "https://sandbox.waafipay.com/asm"
)

// Credentials identify the merchant; they come from the BitPlus Config record.
type Credentials struct {
	MerchantUID, APIUserID, APIKey string
}

func (c Credentials) Complete() bool {
	return c.MerchantUID != "" && c.APIUserID != "" && c.APIKey != ""
}

type Purchase struct {
	AccountNo   string // payer wallet, international format without "+", e.g. 252611111111
	ReferenceID string // unique per attempt; WaafiPay uses it to reject duplicates
	InvoiceID   string
	Amount      string // at most two decimals
	Currency    string
	Description string
}

// Outcome of a purchase the provider answered.
type Outcome int

const (
	Approved Outcome = iota // money was taken from the customer
	Declined                // definitely not charged (rejected, wrong PIN, no funds, bad request…)
	Unclear                 // answered, but neither approved nor an error: needs a manual check
)

type Result struct {
	Outcome       Outcome
	TransactionID string
	Code          string // responseCode, "2001" on success
	Message       string // responseMsg
}

type Client struct {
	URL  string
	HTTP *http.Client
}

// New returns a client. The timeout is generous because the call stays open
// while the customer reads the prompt and enters their PIN.
func New(url string) *Client {
	if url == "" {
		url = ProductionURL
	}
	return &Client{URL: url, HTTP: &http.Client{Timeout: 5 * time.Minute}}
}

// Purchase requests a payment. A non-nil error means the outcome is unknown
// (network failure, timeout, unreadable reply): the customer may or may not
// have been charged, so the caller must not simply retry.
func (c *Client) Purchase(ctx context.Context, cred Credentials, p Purchase) (Result, error) {
	id := make([]byte, 16)
	if _, err := rand.Read(id); err != nil {
		return Result{}, err
	}
	body, err := json.Marshal(map[string]any{
		"schemaVersion": "1.0",
		"requestId":     hex.EncodeToString(id),
		"timestamp":     time.Now().Format("2006-01-02 15:04:05.000"),
		"channelName":   "WEB",
		"serviceName":   "API_PURCHASE",
		"serviceParams": map[string]any{
			"merchantUid":   cred.MerchantUID,
			"apiUserId":     cred.APIUserID,
			"apiKey":        cred.APIKey,
			"paymentMethod": "MWALLET_ACCOUNT",
			"payerInfo":     map[string]string{"accountNo": p.AccountNo},
			"transactionInfo": map[string]string{
				"referenceId": p.ReferenceID,
				"invoiceId":   p.InvoiceID,
				"amount":      p.Amount,
				"currency":    p.Currency,
				"description": p.Description,
			},
		},
	})
	if err != nil {
		return Result{}, err
	}
	req, err := http.NewRequestWithContext(ctx, http.MethodPost, c.URL, bytes.NewReader(body))
	if err != nil {
		return Result{}, err
	}
	req.Header.Set("Content-Type", "application/json")
	resp, err := c.HTTP.Do(req)
	if err != nil {
		return Result{}, fmt.Errorf("waafi: request failed: %w", err)
	}
	defer resp.Body.Close()
	raw, err := io.ReadAll(io.LimitReader(resp.Body, 1<<20))
	if err != nil {
		return Result{}, fmt.Errorf("waafi: reading reply: %w", err)
	}
	var reply struct {
		ResponseCode string `json:"responseCode"`
		ResponseMsg  string `json:"responseMsg"`
		Params       struct {
			State         string `json:"state"`
			TransactionID string `json:"transactionId"`
		} `json:"params"`
	}
	if err := json.Unmarshal(raw, &reply); err != nil || reply.ResponseCode == "" {
		return Result{}, fmt.Errorf("waafi: unreadable reply (HTTP %d)", resp.StatusCode)
	}

	res := Result{TransactionID: reply.Params.TransactionID, Code: reply.ResponseCode, Message: reply.ResponseMsg}
	switch {
	case reply.ResponseCode != "2001":
		res.Outcome = Declined
	case strings.EqualFold(reply.Params.State, "APPROVED"):
		res.Outcome = Approved
	default:
		// 2001 only means the request was accepted; the state decides.
		res.Outcome = Unclear
		res.Message = strings.TrimSpace(reply.ResponseMsg + " state=" + reply.Params.State)
	}
	return res, nil
}
