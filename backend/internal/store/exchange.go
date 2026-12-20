package store

import (
	"context"
	"fmt"
	"slices"
	"strings"

	"github.com/jackc/pgx/v5"
	"github.com/shopspring/decimal"

	"bitplus/internal/models"
)

// Allowed exchange_status transitions (same table the Frappe app enforced).
var transitions = map[string][]string{
	models.StatusPending:             {models.StatusPaymentVerification, models.StatusCanceled, models.StatusFailed},
	models.StatusPaymentVerification: {models.StatusProcessing, models.StatusCanceled, models.StatusFailed},
	models.StatusProcessing:          {models.StatusCompleted, models.StatusCanceled, models.StatusFailed},
	models.StatusCompleted:           {models.StatusCanceled},
}

// A customer may only say "I have paid" or back out before paying.
var customerTransitions = map[string][]string{
	models.StatusPending: {models.StatusPaymentVerification, models.StatusCanceled},
}

var notificationText = map[string]string{
	models.StatusPending:             "Your transaction is pending approval.",
	models.StatusPaymentVerification: "Your transaction is under payment verification.",
	models.StatusProcessing:          "Your transaction is being processed.",
	models.StatusCompleted:           "Your transaction has been successfully completed.",
	models.StatusCanceled:            "Your transaction has been canceled.",
	models.StatusFailed:              "Your transaction has failed.",
}

// AllowedTransitions lists the statuses the given user may move t to.
func AllowedTransitions(t models.BitTransaction, actor models.User) []string {
	table := customerTransitions
	if actor.IsAdmin() {
		table = transitions
	}
	if next := table[t.ExchangeStatus]; next != nil {
		return next
	}
	return []string{}
}

type NewTransaction struct {
	FromExchange     string          `json:"from_exchange"`
	ToExchange       string          `json:"to_exchange"`
	Amount           decimal.Decimal `json:"amount"`
	FromName         string          `json:"from_name"`
	FromNumber       string          `json:"from_number"`
	FromNetwork      string          `json:"from_network"`
	ToName           string          `json:"to_name"`
	ToNumber         string          `json:"to_number"`
	ToNetwork        string          `json:"to_network"`
	PaymentGatewayID *int64          `json:"payment_gateway_id"`
}

// Fees computes the service fee, the broker's share of it and what the
// customer receives. rate and brokerRate are percentages.
func Fees(amount, rate, brokerRate decimal.Decimal) (serviceFee, brokerFee, balance decimal.Decimal) {
	serviceFee = amount.Mul(rate).Div(hundred).Round(2)
	brokerFee = serviceFee.Mul(brokerRate).Div(hundred).Round(2)
	return serviceFee, brokerFee, amount.Sub(serviceFee)
}

func (s *Store) CreateTransaction(ctx context.Context, user models.User, in NewTransaction) (models.BitTransaction, error) {
	var out models.BitTransaction
	for _, f := range []*string{&in.FromName, &in.FromNumber, &in.FromNetwork, &in.ToName, &in.ToNumber, &in.ToNetwork} {
		*f = strings.TrimSpace(*f)
	}
	if err := checkAmount(in.Amount); err != nil {
		return out, err
	}
	if in.FromExchange == in.ToExchange {
		return out, invalid("From and to currency must be different.")
	}
	if in.FromName == "" || in.FromNumber == "" || in.ToName == "" || in.ToNumber == "" {
		return out, invalid("Sender and receiver name and number are required.")
	}

	err := pgx.BeginFunc(ctx, s.Pool, func(tx pgx.Tx) error {
		rates, err := many[models.ExchangeRate](ctx, tx,
			`SELECT * FROM exchange_rates WHERE currency = ANY($1)`, []string{in.FromExchange, in.ToExchange})
		if err != nil {
			return err
		}
		if len(rates) != 2 {
			return invalid("Unsupported currency pair %s → %s.", in.FromExchange, in.ToExchange)
		}
		// The fee percentage comes from the currency being bought (to_exchange).
		rate := rates[0]
		if rate.Currency != in.ToExchange {
			rate = rates[1]
		}
		serviceFee, brokerFee, balance := Fees(in.Amount, rate.Rate, rate.BrokerRate)
		if !balance.IsPositive() {
			return invalid("Amount is too small to cover the service fee.")
		}

		gw := models.PaymentGateway{PaymentType: in.FromExchange}
		if in.PaymentGatewayID != nil {
			gw, err = one[models.PaymentGateway](ctx, tx,
				`SELECT * FROM payment_gateways WHERE id = $1 AND enabled`, *in.PaymentGatewayID)
			if err == ErrNotFound {
				return invalid("Payment gateway is not available.")
			} else if err != nil {
				return err
			}
		}

		out, err = one[models.BitTransaction](ctx, tx, `
			INSERT INTO bit_transactions (
				user_id, full_name, number, from_exchange, to_exchange, amount, rate, broker_rate,
				service_fee, broker_fee, balance, from_name, from_number, from_network,
				to_name, to_number, to_network, payment_gateway_id, gateway_name, gateway_number,
				manual_script, logo, payment_type)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9, $10, $11, $12, $13, $14, $15, $16, $17, $18, $19, $20, $21, $22, $23)
			RETURNING *`,
			user.ID, user.FullName, user.Phone, in.FromExchange, in.ToExchange, in.Amount, rate.Rate, rate.BrokerRate,
			serviceFee, brokerFee, balance, in.FromName, in.FromNumber, in.FromNetwork,
			in.ToName, in.ToNumber, in.ToNetwork, in.PaymentGatewayID, gw.Gateway, gw.Number,
			gw.ManualScript, gw.Logo, gw.PaymentType)
		if err != nil {
			return err
		}
		_, err = tx.Exec(ctx,
			`INSERT INTO bit_transaction_history (transaction_id, status, created_by) VALUES ($1, $2, $3)`,
			out.ID, models.StatusPending, user.ID)
		return err
	})
	return out, err
}

// GetTransaction returns the transaction if the actor owns it or is an admin.
func (s *Store) GetTransaction(ctx context.Context, id int64, actor models.User) (models.BitTransaction, error) {
	t, err := one[models.BitTransaction](ctx, s.Pool, `SELECT * FROM bit_transactions WHERE id = $1`, id)
	if err == nil && !actor.IsAdmin() && t.UserID != actor.ID {
		return models.BitTransaction{}, ErrNotFound
	}
	return t, err
}

func (s *Store) TransactionHistory(ctx context.Context, id int64) ([]models.History, error) {
	return many[models.History](ctx, s.Pool,
		`SELECT * FROM bit_transaction_history WHERE transaction_id = $1 ORDER BY id`, id)
}

func (s *Store) UserTransactions(ctx context.Context, userID int64) ([]models.BitTransaction, decimal.Decimal, error) {
	list, err := many[models.BitTransaction](ctx, s.Pool,
		`SELECT * FROM bit_transactions WHERE user_id = $1 ORDER BY id DESC LIMIT 300`, userID)
	if err != nil {
		return nil, decimal.Zero, err
	}
	var total decimal.Decimal
	err = s.Pool.QueryRow(ctx, `
		SELECT COALESCE(SUM(balance), 0) FROM bit_transactions
		WHERE user_id = $1 AND exchange_status = 'Completed'`, userID).Scan(&total)
	return list, total, err
}

func (s *Store) AllTransactions(ctx context.Context, status string) ([]models.BitTransaction, error) {
	return many[models.BitTransaction](ctx, s.Pool, `
		SELECT * FROM bit_transactions WHERE ($1 = '' OR exchange_status = $1)
		ORDER BY id DESC LIMIT 300`, status)
}

type StatusChange struct {
	Status string `json:"status"`
	// FromNumber is set by a customer reporting a payment: the number or wallet
	// they actually paid from, which staff match against the money received.
	FromNumber        string `json:"from_number"`
	SendNotification  *bool  `json:"send_notification"` // admin only; defaults to true
	NotificationTitle string `json:"notification_title"`
	NotificationText  string `json:"notification_text"`
}

// StatusResult is what the caller needs to deliver notifications after commit.
type StatusResult struct {
	Transaction  models.BitTransaction
	Previous     string
	Notification *models.Notification // nil when no customer notification was requested
}

// ChangeStatus moves a transaction through its workflow and books the money
// movements that belong to the new status, all in one database transaction:
//
//	Processing → deposit what we received (customer amount, our fee, broker fee)
//	Completed  → pay out to the customer from the to-currency account
//	Canceled / Failed → reverse every movement booked so far
func (s *Store) ChangeStatus(ctx context.Context, id int64, actor models.User, in StatusChange) (StatusResult, error) {
	var res StatusResult
	err := pgx.BeginFunc(ctx, s.Pool, func(tx pgx.Tx) error {
		t, err := one[models.BitTransaction](ctx, tx, `SELECT * FROM bit_transactions WHERE id = $1 FOR UPDATE`, id)
		if err != nil {
			return err
		}
		if !actor.IsAdmin() && t.UserID != actor.ID {
			return ErrNotFound
		}
		if !slices.Contains(AllowedTransitions(t, actor), in.Status) {
			return invalid("Cannot change Exchange Status from %s to %s.", t.ExchangeStatus, in.Status)
		}

		switch in.Status {
		case models.StatusProcessing:
			_, err = post(ctx, tx, depositPostings(t), &t.ID, actorID(actor))
		case models.StatusCompleted:
			_, err = post(ctx, tx, []posting{{
				Account: "User Transaction Account - " + t.ToExchange,
				Type:    models.TypeWithdraw,
				Amount:  t.Balance,
				Remarks: fmt.Sprintf("Payout for %s to %s: %s %s.",
					t.Code, party(t.ToName, t.ToNumber, t.ToNetwork), t.Balance.StringFixed(2), t.ToExchange),
			}}, &t.ID, actorID(actor))
		case models.StatusCanceled, models.StatusFailed:
			// While a provider payment is unresolved the customer may still be
			// charged; closing the transaction now would orphan that money.
			var inFlight bool
			if err = tx.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM payments WHERE bit_transaction_id = $1
				AND state IN ('PENDING', 'UNKNOWN'))`, t.ID).Scan(&inFlight); err != nil {
				return err
			}
			if inFlight {
				return invalid("A payment for this transaction is still in progress. Wait for it to finish or resolve it first.")
			}
			var booked []models.AccountTransaction
			booked, err = many[models.AccountTransaction](ctx, tx, accountTxSelect+`
				WHERE t.bit_transaction_id = $1 AND t.reverses_id IS NULL AND t.canceled_at IS NULL
				ORDER BY t.id FOR UPDATE OF t`, t.ID)
			if err == nil {
				err = reverse(ctx, tx, booked, t.Code+" "+strings.ToLower(in.Status), &t.ID, actorID(actor))
			}
		}
		if err != nil {
			return err
		}

		res.Previous = t.ExchangeStatus
		res.Transaction, err = one[models.BitTransaction](ctx, tx, `
			UPDATE bit_transactions SET exchange_status = $2, from_number = $3, updated_at = now()
			WHERE id = $1 RETURNING *`,
			t.ID, in.Status, paidFrom(t, in))
		if err != nil {
			return err
		}

		// Customers are not notified about their own actions.
		send := actor.IsAdmin() && (in.SendNotification == nil || *in.SendNotification)
		title, text := "", ""
		if send {
			title, text = strings.TrimSpace(in.NotificationTitle), strings.TrimSpace(in.NotificationText)
			if title == "" {
				title = "Transaction Update"
			}
			if text == "" {
				text = notificationText[in.Status]
			}
			n, err := one[models.Notification](ctx, tx, `
				INSERT INTO notifications (user_id, transaction_id, title, body)
				VALUES ($1, $2, $3, $4) RETURNING *`, t.UserID, t.ID, title, text)
			if err != nil {
				return err
			}
			res.Notification = &n
		}
		_, err = tx.Exec(ctx, `
			INSERT INTO bit_transaction_history
				(transaction_id, previous_status, status, send_notification, notification_title, notification_text, created_by)
			VALUES ($1, $2, $3, $4, $5, $6, $7)`,
			t.ID, t.ExchangeStatus, in.Status, send, title, text, actorID(actor))
		return err
	})
	return res, err
}

// paidFrom is the sender number after a status change. It can only change while
// the payment is being reported; from verification on it is part of the record.
func paidFrom(t models.BitTransaction, in StatusChange) string {
	if n := strings.TrimSpace(in.FromNumber); n != "" && in.Status == models.StatusPaymentVerification {
		return n
	}
	return t.FromNumber
}

// depositPostings splits the received amount: the customer's net amount, our
// fee (service fee minus the broker's share) and the broker's share. The three
// add up to exactly the amount the customer sent.
func depositPostings(t models.BitTransaction) []posting {
	cur := t.FromExchange
	return []posting{
		{
			Account: "User Transaction Account - " + cur,
			Type:    models.TypeDeposit,
			Amount:  t.Balance,
			Remarks: fmt.Sprintf("%s: deposit from %s to %s. Amount sent: %s %s, user will receive %s %s after service fee.",
				t.Code, party(t.FromName, t.FromNumber, t.FromNetwork), party(t.ToName, t.ToNumber, t.ToNetwork),
				t.Amount.StringFixed(2), t.FromExchange, t.Balance.StringFixed(2), t.ToExchange),
		},
		{
			Account: "Fee Collection Account - " + cur,
			Type:    models.TypeDeposit,
			Amount:  t.ServiceFee.Sub(t.BrokerFee),
			Remarks: fmt.Sprintf("%s: service fee of %s %s after subtracting broker fee.", t.Code, t.ServiceFee.Sub(t.BrokerFee).StringFixed(2), cur),
		},
		{
			Account: "Broker Account - " + cur,
			Type:    models.TypeDeposit,
			Amount:  t.BrokerFee,
			Remarks: fmt.Sprintf("%s: broker share of %s %s from the transaction fee.", t.Code, t.BrokerFee.StringFixed(2), cur),
		},
	}
}

// party formats "name (number, network)", leaving out an empty network.
func party(name, number, network string) string {
	if network == "" {
		return fmt.Sprintf("%s (%s)", name, number)
	}
	return fmt.Sprintf("%s (%s, %s)", name, number, network)
}

// TransactionByCode looks a transaction up by its BTR-… reference (the Frappe
// document name), with the same visibility rule as GetTransaction.
func (s *Store) TransactionByCode(ctx context.Context, code string, actor models.User) (models.BitTransaction, error) {
	t, err := one[models.BitTransaction](ctx, s.Pool, `SELECT * FROM bit_transactions WHERE code = $1`, code)
	if err == nil && !actor.IsAdmin() && t.UserID != actor.ID {
		return models.BitTransaction{}, ErrNotFound
	}
	return t, err
}

// HistoryDocs lists history entries with their transaction fields, newest
// first: one user's, or everyone's when userID is 0.
func (s *Store) HistoryDocs(ctx context.Context, userID int64) ([]models.HistoryDoc, error) {
	return many[models.HistoryDoc](ctx, s.Pool, `
		SELECT h.*, t.code, t.user_id, t.number, t.to_name, t.to_number, t.amount
		FROM bit_transaction_history h JOIN bit_transactions t ON t.id = h.transaction_id
		WHERE ($1::bigint = 0 OR t.user_id = $1)
		ORDER BY h.id DESC LIMIT 1000`, userID)
}

// MarkHistorySeen flags one history entry as read; userID 0 skips the ownership check.
func (s *Store) MarkHistorySeen(ctx context.Context, id, userID int64, seen bool) error {
	return affected(s.Pool.Exec(ctx, `
		UPDATE bit_transaction_history h SET seen = $3
		FROM bit_transactions t
		WHERE h.id = $1 AND t.id = h.transaction_id AND ($2::bigint = 0 OR t.user_id = $2)`, id, userID, seen))
}

// ---- notifications ----

func (s *Store) AllNotifications(ctx context.Context) ([]models.AdminNotification, error) {
	return many[models.AdminNotification](ctx, s.Pool, `
		SELECT n.*, u.full_name, u.phone FROM notifications n JOIN users u ON u.id = n.user_id
		ORDER BY n.id DESC LIMIT 300`)
}

// CreateNotification stores a message for one user (the "Bit Notification" doctype).
func (s *Store) CreateNotification(ctx context.Context, userID int64, title, body string) (models.Notification, error) {
	title, body = strings.TrimSpace(title), strings.TrimSpace(body)
	if title == "" || body == "" {
		return models.Notification{}, invalid("Notification title and text are required.")
	}
	return one[models.Notification](ctx, s.Pool, `
		INSERT INTO notifications (user_id, title, body) VALUES ($1, $2, $3) RETURNING *`, userID, title, body)
}

func (s *Store) ListNotifications(ctx context.Context, userID int64) ([]models.Notification, error) {
	return many[models.Notification](ctx, s.Pool,
		`SELECT * FROM notifications WHERE user_id = $1 ORDER BY id DESC LIMIT 100`, userID)
}

// MarkNotificationsSeen marks one notification (id > 0) or all of the user's.
func (s *Store) MarkNotificationsSeen(ctx context.Context, userID, id int64) error {
	_, err := s.Pool.Exec(ctx,
		`UPDATE notifications SET seen = TRUE WHERE user_id = $1 AND ($2::bigint = 0 OR id = $2)`, userID, id)
	return err
}

// ---- dashboard ----

// Charts returns the three dashboard series the Frappe workspace showed.
// Buckets with no rows are returned as zero so the lines are continuous.
func (s *Store) Charts(ctx context.Context) (models.Charts, error) {
	var c models.Charts
	var err error
	if c.Transactions, err = many[models.ChartPoint](ctx, s.Pool, `
		SELECT d::timestamptz AS day, count(t.id)::numeric AS value
		FROM generate_series(current_date - 6, current_date, interval '1 day') d
		LEFT JOIN bit_transactions t ON t.created_at >= d AND t.created_at < d + interval '1 day'
		GROUP BY d ORDER BY d`); err != nil {
		return c, err
	}
	if c.BrokerProfit, err = many[models.ChartPoint](ctx, s.Pool, `
		SELECT d::timestamptz AS day, COALESCE(sum(t.amount), 0) AS value
		FROM generate_series(date_trunc('week', current_date) - interval '4 weeks',
		                     date_trunc('week', current_date), interval '1 week') d
		LEFT JOIN (
			SELECT t.created_at, t.amount FROM account_transactions t
			JOIN accounts a ON a.id = t.account_id
			WHERE a.account_name = 'Broker Account' AND t.type = 'Deposit'
			  AND t.bit_transaction_id IS NOT NULL AND t.reverses_id IS NULL AND t.canceled_at IS NULL
		) t ON t.created_at >= d AND t.created_at < d + interval '1 week'
		GROUP BY d ORDER BY d`); err != nil {
		return c, err
	}
	c.Customers, err = many[models.ChartPoint](ctx, s.Pool, `
		SELECT d::timestamptz AS day, count(u.id)::numeric AS value
		FROM generate_series(current_date - 29, current_date, interval '1 day') d
		LEFT JOIN users u ON u.role = 'customer' AND u.created_at >= d AND u.created_at < d + interval '1 day'
		GROUP BY d ORDER BY d`)
	return c, err
}

func (s *Store) Stats(ctx context.Context) (models.Stats, error) {
	return one[models.Stats](ctx, s.Pool, `
		SELECT
			(SELECT count(*) FROM users WHERE role = 'customer') AS total_users,
			(SELECT count(*) FROM accounts) AS total_accounts,
			count(*) AS total_transactions,
			count(*) FILTER (WHERE exchange_status = 'Pending') AS pending,
			count(*) FILTER (WHERE exchange_status = 'Payment Verification') AS payment_verification,
			count(*) FILTER (WHERE exchange_status = 'Processing') AS processing,
			count(*) FILTER (WHERE exchange_status = 'Completed') AS completed,
			COALESCE(sum(balance) FILTER (WHERE exchange_status = 'Completed'), 0) AS total_exchanged,
			COALESCE(sum(service_fee - broker_fee) FILTER (WHERE exchange_status = 'Completed'), 0) AS service_fees,
			COALESCE(sum(broker_fee) FILTER (WHERE exchange_status = 'Completed'), 0) AS broker_profit
		FROM bit_transactions`)
}
