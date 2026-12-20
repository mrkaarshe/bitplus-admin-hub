package store

import (
	"context"

	"github.com/jackc/pgx/v5"
	"github.com/shopspring/decimal"

	"bitplus/internal/models"
)

// SeedDemo adds sample gateways and opening float so the exchange flow can be
// tried end to end on an empty database. It does nothing once any payment
// gateway exists. Development only (SEED_DEMO=true).
func (s *Store) SeedDemo(ctx context.Context) error {
	return pgx.BeginFunc(ctx, s.Pool, func(tx pgx.Tx) error {
		var n int
		if err := tx.QueryRow(ctx, `SELECT count(*) FROM payment_gateways`).Scan(&n); err != nil || n > 0 {
			return err
		}
		if _, err := tx.Exec(ctx, `
			INSERT INTO payment_gateways (gateway, number, manual_script, payment_type) VALUES
				('EVC Plus', '0610000001', '*712*0610000001*{amount}#', 'USD'),
				('eDahab', '0620000001', '*110*0620000001*{amount}#', 'USD'),
				('USDT (TRC20)', 'TDemoWalletAddressReplaceMe000000001', '', 'USDT')`); err != nil {
			return err
		}
		float := decimal.NewFromInt(10000)
		_, err := post(ctx, tx, []posting{
			{Account: "User Transaction Account - USD", Type: models.TypeDeposit, Amount: float, Remarks: "Demo opening float"},
			{Account: "User Transaction Account - USDT", Type: models.TypeDeposit, Amount: float, Remarks: "Demo opening float"},
		}, nil, nil)
		return err
	})
}
