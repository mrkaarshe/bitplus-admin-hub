package api

import (
	"context"
	"errors"
	"log"
	"time"

	"github.com/gin-gonic/gin"

	"bitplus/internal/models"
	"bitplus/internal/store"
	"bitplus/internal/waafi"
)

// collectPayment sends a WaafiPay prompt to the customer's phone and waits
// for them to approve it. On approval the transaction moves to Processing and
// the deposit is booked, with no staff verification needed.
//
// Order matters for safety:
//  1. the attempt is saved first (a second request for the same transaction is refused),
//  2. then the provider is called,
//  3. then the answer is saved. If the answer never arrives the attempt is
//     kept as UNKNOWN and staff resolve it after checking the merchant account;
//     it is never retried automatically, because the customer may have paid.
//
// The work uses its own context: once the prompt is out, a dropped client
// connection must not stop us recording the result.
func (s *Server) collectPayment(txID int64, actor models.User) (models.BitTransaction, error) {
	if !s.cfg.WaafiEnabled {
		return models.BitTransaction{}, store.ValidationError("Automatic payment is turned off. Pay manually, then confirm the payment.")
	}
	ctx, cancel := context.WithTimeout(bg, 6*time.Minute)
	defer cancel()

	cfg, err := s.store.GetConfig(ctx)
	if err != nil {
		return models.BitTransaction{}, err
	}
	cred := waafi.Credentials{MerchantUID: cfg.MerchantUID, APIUserID: cfg.APIUserID, APIKey: cfg.APIKey}
	if !cred.Complete() {
		return models.BitTransaction{}, store.ValidationError("WaafiPay is not set up yet. Add the merchant UID, API user ID and API key in the app settings.")
	}

	p, t, err := s.store.BeginPayment(ctx, txID, actor)
	if err != nil {
		return t, err
	}

	res, err := s.waafi.Purchase(ctx, cred, waafi.Purchase{
		AccountNo:   p.PayerAccount,
		ReferenceID: p.ReferenceID,
		InvoiceID:   t.Code,
		Amount:      p.Amount.StringFixed(2),
		Currency:    p.Currency,
		Description: "BitPlus exchange " + t.Code,
	})
	if err != nil || res.Outcome == waafi.Unclear {
		message := res.Message
		if err != nil {
			message = err.Error()
		}
		log.Printf("payments: %s outcome unknown: %s", p.ReferenceID, message)
		if _, ferr := s.store.FinishPayment(ctx, p.ID, store.PaymentUnknown, res.TransactionID, res.Code, message); ferr != nil {
			log.Printf("payments: saving %s: %v", p.ReferenceID, ferr)
		}
		return t, store.ValidationError("We could not confirm the payment. Do not pay again: our team will check it and update your transaction.")
	}
	if res.Outcome == waafi.Declined {
		if _, ferr := s.store.FinishPayment(ctx, p.ID, store.PaymentFailed, res.TransactionID, res.Code, res.Message); ferr != nil {
			log.Printf("payments: saving %s: %v", p.ReferenceID, ferr)
		}
		return t, store.ValidationError("The payment was not completed (" + res.Message + "). You can try again.")
	}

	// Approved: the customer has been charged. From here on every failure is
	// logged loudly, because money was received.
	if _, err := s.store.FinishPayment(ctx, p.ID, store.PaymentApproved, res.TransactionID, res.Code, res.Message); err != nil {
		log.Printf("payments: PAID BUT NOT RECORDED %s (waafi tx %s): %v", p.ReferenceID, res.TransactionID, err)
		return t, err
	}
	return s.confirmPayment(ctx, t.ID, p.ReferenceID)
}

func (s *Server) confirmPayment(ctx context.Context, txID int64, reference string) (models.BitTransaction, error) {
	result, err := s.store.ConfirmPayment(ctx, txID)
	if err != nil {
		log.Printf("payments: PAID BUT TRANSACTION NOT ADVANCED %s: %v", reference, err)
		return models.BitTransaction{}, store.ValidationError("Your payment was received. Our team will finish processing your transaction shortly.")
	}
	s.afterStatusChange(result)
	return result.Transaction, nil
}

// payTransaction: POST /api/v1/transactions/:id/pay (the owner, or staff on their behalf).
func (s *Server) payTransaction(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	t, err := s.collectPayment(id, currentUser(c))
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, t)
}

// resolvePayment: staff decide an attempt the provider never confirmed.
func (s *Server) resolvePayment(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	var in struct {
		Received bool `json:"received"`
	}
	if !bind(c, &in) {
		return
	}
	p, err := s.store.ResolvePayment(c, id, in.Received, currentUser(c).ID)
	if err != nil {
		fail(c, err)
		return
	}
	if in.Received {
		if _, err := s.confirmPayment(c, p.BitTransactionID, p.ReferenceID); err != nil {
			fail(c, err)
			return
		}
	}
	ok(c, p)
}

// fPayTransaction: /api/method/bitplus.api.pay_transaction?transaction=BTR-… for the mobile app.
func (s *Server) fPayTransaction(c *gin.Context) {
	u := currentUser(c)
	t, err := s.store.TransactionByCode(c, str(fArgs(c), "transaction"), u)
	if err != nil {
		fFail(c, err)
		return
	}
	paid, err := s.collectPayment(t.ID, u)
	var v store.ValidationError
	if errors.As(err, &v) {
		fMessage(c, gin.H{"success": false, "message": v.Error(), "data": txDoc(t)})
		return
	}
	if err != nil {
		fFail(c, err)
		return
	}
	fMessage(c, gin.H{"success": true, "message": "Payment received.", "data": txDoc(paid)})
}
