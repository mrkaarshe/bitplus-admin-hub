package store

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"strings"

	"github.com/jackc/pgx/v5"

	"bitplus/internal/models"
)

const (
	PaymentPending  = "PENDING"
	PaymentApproved = "APPROVED"
	PaymentFailed   = "FAILED"
	PaymentUnknown  = "UNKNOWN"
)

// System is the actor for automatic steps (a confirmed payment moving a
// transaction forward). It has staff rights and no user id.
var System = models.User{Role: models.RoleAdmin, FullName: "System"}

// actorID is the created_by value for an actor: NULL for System.
func actorID(u models.User) *int64 {
	if u.ID == 0 {
		return nil
	}
	return &u.ID
}

// WalletAccount converts a Somali mobile number to the international form
// payment providers expect (252XXXXXXXXX, no "+" and no leading zero).
func WalletAccount(number string) (string, error) {
	n := strings.NewReplacer("+", "", " ", "", "-", "").Replace(strings.TrimSpace(number))
	n = strings.TrimPrefix(n, "00")
	switch {
	case len(n) == 10 && strings.HasPrefix(n, "0"):
		n = "252" + n[1:]
	case len(n) == 9:
		n = "252" + n
	}
	if len(n) != 12 || !strings.HasPrefix(n, "252") || strings.Trim(n, "0123456789") != "" {
		return "", invalid("%q is not a valid mobile wallet number. Use the format 25261XXXXXXX.", number)
	}
	return n, nil
}

// canRequestPayment returns nil when a provider payment prompt may be sent
// for t, or the reason it may not.
func (s *Store) canRequestPayment(ctx context.Context, q querier, t models.BitTransaction) error {
	if t.ExchangeStatus != models.StatusPending {
		return invalid("Payment can only be requested while the transaction is Pending (it is %s).", t.ExchangeStatus)
	}
	if t.FromExchange != "USD" {
		return invalid("Only USD mobile money payments can be requested automatically.")
	}
	if t.PaymentGatewayID == nil {
		return invalid("This transaction has no payment gateway.")
	}
	gw, err := one[models.PaymentGateway](ctx, q, `SELECT * FROM payment_gateways WHERE id = $1`, *t.PaymentGatewayID)
	if err != nil {
		return err
	}
	if gw.Provider != "waafi" {
		return invalid("%s is a manual gateway: the customer pays and staff verify it.", gw.Gateway)
	}
	return nil
}

// CanRequestPayment is the read-only check used to show or hide the button.
func (s *Store) CanRequestPayment(ctx context.Context, t models.BitTransaction) bool {
	if s.canRequestPayment(ctx, s.Pool, t) != nil {
		return false
	}
	var open bool
	err := s.Pool.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM payments WHERE bit_transaction_id = $1
		AND state IN ('PENDING', 'APPROVED', 'UNKNOWN'))`, t.ID).Scan(&open)
	return err == nil && !open
}

// BeginPayment records a payment attempt before the provider is called. The
// unique index on open attempts makes a second concurrent request fail here,
// so a customer cannot be prompted (or charged) twice for one transaction.
func (s *Store) BeginPayment(ctx context.Context, txID int64, actor models.User) (models.Payment, models.BitTransaction, error) {
	var p models.Payment
	var t models.BitTransaction
	err := pgx.BeginFunc(ctx, s.Pool, func(tx pgx.Tx) error {
		var err error
		t, err = one[models.BitTransaction](ctx, tx, `SELECT * FROM bit_transactions WHERE id = $1 FOR UPDATE`, txID)
		if err != nil {
			return err
		}
		if !actor.IsAdmin() && t.UserID != actor.ID {
			return ErrNotFound
		}
		if err := s.canRequestPayment(ctx, tx, t); err != nil {
			return err
		}
		account, err := WalletAccount(t.FromNumber)
		if err != nil {
			return err
		}
		suffix := make([]byte, 4)
		if _, err := rand.Read(suffix); err != nil {
			return err
		}
		p, err = one[models.Payment](ctx, tx, `
			INSERT INTO payments (bit_transaction_id, reference_id, payer_account, amount, currency)
			VALUES ($1, $2, $3, $4, $5) RETURNING *`,
			t.ID, t.Code+"-"+hex.EncodeToString(suffix), account, t.Amount, t.FromExchange)
		if errors.Is(err, ErrConflict) {
			return invalid("A payment for this transaction is already in progress or has been received.")
		}
		return err
	})
	return p, t, err
}

// FinishPayment stores the provider's answer for an attempt that is still PENDING.
func (s *Store) FinishPayment(ctx context.Context, id int64, state, providerTxID, code, message string) (models.Payment, error) {
	return one[models.Payment](ctx, s.Pool, `
		UPDATE payments SET state = $2, provider_transaction_id = $3, response_code = $4, message = $5, updated_at = now()
		WHERE id = $1 AND state = 'PENDING' RETURNING *`, id, state, providerTxID, code, message)
}

// ResolvePayment is the manual decision on an attempt whose outcome the
// provider never confirmed (PENDING after a crash, or UNKNOWN).
func (s *Store) ResolvePayment(ctx context.Context, id int64, received bool, adminID int64) (models.Payment, error) {
	state, note := PaymentFailed, "Marked as not received by staff"
	if received {
		state, note = PaymentApproved, "Marked as received by staff"
	}
	p, err := one[models.Payment](ctx, s.Pool, `
		UPDATE payments SET state = $2, message = $3, resolved_by = $4, updated_at = now()
		WHERE id = $1 AND state IN ('PENDING', 'UNKNOWN') RETURNING *`, id, state, note, adminID)
	if errors.Is(err, ErrNotFound) {
		return p, invalid("This payment is already settled.")
	}
	return p, err
}

func (s *Store) PaymentsFor(ctx context.Context, txID int64) ([]models.Payment, error) {
	return many[models.Payment](ctx, s.Pool, `SELECT * FROM payments WHERE bit_transaction_id = $1 ORDER BY id DESC`, txID)
}

// ConfirmPayment moves a paid transaction to Processing (through Payment
// Verification, so the history stays complete), which books the deposit.
// The customer is notified once, for the final status.
func (s *Store) ConfirmPayment(ctx context.Context, txID int64) (StatusResult, error) {
	quiet := false
	if _, err := s.ChangeStatus(ctx, txID, System, StatusChange{Status: models.StatusPaymentVerification, SendNotification: &quiet}); err != nil {
		return StatusResult{}, err
	}
	return s.ChangeStatus(ctx, txID, System, StatusChange{
		Status:           models.StatusProcessing,
		NotificationText: "Your payment was received. Your transaction is being processed.",
	})
}
