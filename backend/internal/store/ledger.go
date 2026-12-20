package store

import (
	"context"
	"strings"

	"github.com/jackc/pgx/v5"
	"github.com/shopspring/decimal"

	"bitplus/internal/models"
)

const (
	accountTxSelect = `SELECT t.*, a.name AS account_name
		FROM account_transactions t JOIN accounts a ON a.id = t.account_id`
	ledgerSelect = `SELECT l.*, a.name AS account_name, t.code AS transaction_code
		FROM ledger_entries l
		JOIN accounts a ON a.id = l.account_id
		JOIN account_transactions t ON t.id = l.account_transaction_id`
)

// checkAmount enforces positive money values with at most 2 decimals.
func checkAmount(a decimal.Decimal) error {
	if !a.IsPositive() {
		return invalid("Amount must be greater than 0.")
	}
	if !a.Equal(a.Round(2)) {
		return invalid("Amount cannot have more than 2 decimal places.")
	}
	return nil
}

// ---- accounts ----

func (s *Store) ListAccounts(ctx context.Context) ([]models.Account, error) {
	return many[models.Account](ctx, s.Pool, `SELECT * FROM accounts ORDER BY currency, name`)
}

type NewAccount struct {
	AccountName   string `json:"account_name"`
	AccountType   string `json:"account_type"`
	AccountNumber string `json:"account_number"`
	Currency      string `json:"currency"`
	Network       string `json:"network"`
}

func (s *Store) CreateAccount(ctx context.Context, in NewAccount) (models.Account, error) {
	in.AccountName = strings.TrimSpace(in.AccountName)
	if in.AccountName == "" {
		return models.Account{}, invalid("Account name is required.")
	}
	if !validCurrency(in.Currency) {
		return models.Account{}, invalid("Currency must be USD or USDT.")
	}
	if in.AccountType == "" {
		in.AccountType = "Wallet"
	}
	return one[models.Account](ctx, s.Pool, `
		INSERT INTO accounts (name, account_name, account_type, account_number, currency, network)
		VALUES ($1, $2, $3, $4, $5, $6) RETURNING *`,
		in.AccountName+" - "+in.Currency, in.AccountName, in.AccountType, in.AccountNumber, in.Currency, in.Network)
}

func (s *Store) SetAccountStatus(ctx context.Context, id int64, status string) error {
	if status != "Active" && status != "Inactive" && status != "Suspended" {
		return invalid("Status must be Active, Inactive or Suspended.")
	}
	return affected(s.Pool.Exec(ctx, `UPDATE accounts SET status = $2 WHERE id = $1`, id, status))
}

// ---- postings ----

// posting is one balance movement on one account.
type posting struct {
	Account    string // accounts.name
	Type       string // Deposit | Withdraw
	Amount     decimal.Decimal
	Remarks    string
	ReversesID *int64
}

// post applies the postings inside tx: it locks every touched account (in id
// order, so concurrent calls cannot deadlock), checks funds, updates the
// balance and writes the account transaction plus its ledger entry.
// Zero-amount postings are skipped (e.g. a broker fee at a 0% broker rate).
func post(ctx context.Context, tx pgx.Tx, postings []posting, bitTxID, userID *int64) ([]int64, error) {
	names := make([]string, 0, len(postings))
	for _, p := range postings {
		names = append(names, p.Account)
	}
	rows, err := tx.Query(ctx,
		`SELECT id, name, balance, status FROM accounts WHERE name = ANY($1) ORDER BY id FOR UPDATE`, names)
	if err != nil {
		return nil, err
	}
	type acct struct {
		id      int64
		balance decimal.Decimal
		status  string
	}
	accts := map[string]*acct{}
	for rows.Next() {
		var a acct
		var name string
		if err := rows.Scan(&a.id, &name, &a.balance, &a.status); err != nil {
			return nil, err
		}
		accts[name] = &a
	}
	if err := rows.Err(); err != nil {
		return nil, err
	}

	var ids []int64
	for _, p := range postings {
		if p.Amount.IsZero() {
			continue
		}
		if err := checkAmount(p.Amount); err != nil {
			return nil, err
		}
		a := accts[p.Account]
		if a == nil {
			return nil, invalid("Account %q does not exist.", p.Account)
		}
		if a.status != "Active" {
			return nil, invalid("Account %q is %s.", p.Account, strings.ToLower(a.status))
		}

		before, debit, credit := a.balance, decimal.Zero, decimal.Zero
		switch p.Type {
		case models.TypeDeposit:
			credit = p.Amount
		case models.TypeWithdraw:
			if before.LessThan(p.Amount) {
				return nil, invalid("Insufficient balance in %s. Available balance: %s", p.Account, before.StringFixed(2))
			}
			debit = p.Amount
		default:
			return nil, invalid("Type must be Deposit or Withdraw.")
		}
		a.balance = before.Add(credit).Sub(debit)

		if _, err := tx.Exec(ctx, `UPDATE accounts SET balance = $2 WHERE id = $1`, a.id, a.balance); err != nil {
			return nil, err
		}
		var id int64
		err := tx.QueryRow(ctx, `
			INSERT INTO account_transactions
				(account_id, type, amount, balance, new_balance, remarks, bit_transaction_id, reverses_id, created_by)
			VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9) RETURNING id`,
			a.id, p.Type, p.Amount, before, a.balance, p.Remarks, bitTxID, p.ReversesID, userID).Scan(&id)
		if err != nil {
			return nil, err
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO ledger_entries (account_transaction_id, account_id, debit, credit, balance, remarks)
			VALUES ($1, $2, $3, $4, $5, $6)`,
			id, a.id, debit, credit, a.balance, p.Remarks); err != nil {
			return nil, err
		}
		ids = append(ids, id)
	}
	return ids, nil
}

func opposite(t string) string {
	if t == models.TypeDeposit {
		return models.TypeWithdraw
	}
	return models.TypeDeposit
}

// reverse posts the opposite movement for each given transaction and marks
// the originals canceled.
func reverse(ctx context.Context, tx pgx.Tx, originals []models.AccountTransaction, reason string, bitTxID, userID *int64) error {
	if len(originals) == 0 {
		return nil
	}
	postings := make([]posting, 0, len(originals))
	ids := make([]int64, 0, len(originals))
	for _, o := range originals {
		id := o.ID
		postings = append(postings, posting{
			Account:    o.AccountName,
			Type:       opposite(o.Type),
			Amount:     o.Amount,
			Remarks:    "Reversal of " + o.Code + " (" + reason + ")",
			ReversesID: &id,
		})
		ids = append(ids, id)
	}
	if _, err := post(ctx, tx, postings, bitTxID, userID); err != nil {
		return err
	}
	_, err := tx.Exec(ctx, `UPDATE account_transactions SET canceled_at = now() WHERE id = ANY($1)`, ids)
	return err
}

// ---- manual account transactions (admin deposit / withdraw) ----

type NewAccountTransaction struct {
	AccountID int64           `json:"account_id"`
	Type      string          `json:"type"`
	Amount    decimal.Decimal `json:"amount"`
	Remarks   string          `json:"remarks"`
}

func (s *Store) CreateAccountTransaction(ctx context.Context, in NewAccountTransaction, userID int64) (models.AccountTransaction, error) {
	var out models.AccountTransaction
	if err := checkAmount(in.Amount); err != nil {
		return out, err
	}
	err := pgx.BeginFunc(ctx, s.Pool, func(tx pgx.Tx) error {
		var name string
		if err := tx.QueryRow(ctx, `SELECT name FROM accounts WHERE id = $1`, in.AccountID).Scan(&name); err != nil {
			return mapErr(err)
		}
		ids, err := post(ctx, tx, []posting{{Account: name, Type: in.Type, Amount: in.Amount, Remarks: in.Remarks}}, nil, &userID)
		if err != nil {
			return err
		}
		out, err = one[models.AccountTransaction](ctx, tx, accountTxSelect+` WHERE t.id = $1`, ids[0])
		return err
	})
	return out, err
}

// CancelAccountTransaction reverses a manual deposit/withdraw. Movements
// created by an exchange are reversed by canceling the exchange instead.
func (s *Store) CancelAccountTransaction(ctx context.Context, id, userID int64) error {
	return pgx.BeginFunc(ctx, s.Pool, func(tx pgx.Tx) error {
		t, err := one[models.AccountTransaction](ctx, tx, accountTxSelect+` WHERE t.id = $1 FOR UPDATE OF t`, id)
		if err != nil {
			return err
		}
		switch {
		case t.CanceledAt != nil:
			return invalid("Transaction %s is already canceled.", t.Code)
		case t.ReversesID != nil:
			return invalid("%s is itself a reversal and cannot be canceled.", t.Code)
		case t.BitTransactionID != nil:
			return invalid("%s belongs to an exchange; cancel the exchange transaction instead.", t.Code)
		}
		return reverse(ctx, tx, []models.AccountTransaction{t}, "canceled", nil, &userID)
	})
}

func (s *Store) ListAccountTransactions(ctx context.Context, accountID int64) ([]models.AccountTransaction, error) {
	return many[models.AccountTransaction](ctx, s.Pool,
		accountTxSelect+` WHERE ($1::bigint = 0 OR t.account_id = $1) ORDER BY t.id DESC LIMIT 300`, accountID)
}

func (s *Store) ListLedger(ctx context.Context, accountID int64) ([]models.LedgerEntry, error) {
	return many[models.LedgerEntry](ctx, s.Pool,
		ledgerSelect+` WHERE ($1::bigint = 0 OR l.account_id = $1) ORDER BY l.id DESC LIMIT 300`, accountID)
}
