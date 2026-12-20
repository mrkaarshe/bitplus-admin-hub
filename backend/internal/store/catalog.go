package store

import (
	"context"
	"strings"

	"github.com/shopspring/decimal"

	"bitplus/internal/models"
)

var hundred = decimal.NewFromInt(100)

func validCurrency(c string) bool { return c == "USD" || c == "USDT" }

// ---- config ----

func (s *Store) GetConfig(ctx context.Context) (models.Config, error) {
	return one[models.Config](ctx, s.Pool, `
		SELECT app_title, app_subtitle, app_version, salaam_account_number, evc_number, merchantuid,
		       apiuserid, apikey, dahabshiil_account_number, edahab_number, usdt_token, network,
		       notification_email, contact_number
		FROM config WHERE id = 1`)
}

func (s *Store) UpdateConfig(ctx context.Context, c models.Config) error {
	if strings.TrimSpace(c.AppTitle) == "" {
		return invalid("App title is required.")
	}
	_, err := s.Pool.Exec(ctx, `
		UPDATE config SET app_title = $1, app_subtitle = $2, app_version = $3, salaam_account_number = $4,
			evc_number = $5, merchantuid = $6, apiuserid = $7, apikey = $8, dahabshiil_account_number = $9,
			edahab_number = $10, usdt_token = $11, network = $12, notification_email = $13, contact_number = $14
		WHERE id = 1`,
		c.AppTitle, c.AppSubtitle, c.AppVersion, c.SalaamAccountNumber, c.EVCNumber, c.MerchantUID,
		c.APIUserID, c.APIKey, c.DahabshiilAccountNumber, c.EdahabNumber, c.USDTToken, c.Network,
		c.NotificationEmail, c.ContactNumber)
	return err
}

// ---- exchange rates ----

func (s *Store) ListRates(ctx context.Context) ([]models.ExchangeRate, error) {
	return many[models.ExchangeRate](ctx, s.Pool, `SELECT * FROM exchange_rates ORDER BY currency`)
}

func (s *Store) UpdateRate(ctx context.Context, r models.ExchangeRate) error {
	for _, v := range []decimal.Decimal{r.Rate, r.BrokerRate} {
		if v.IsNegative() || v.GreaterThan(hundred) {
			return invalid("Rates are percentages and must be between 0 and 100.")
		}
	}
	return affected(s.Pool.Exec(ctx,
		`UPDATE exchange_rates SET rate = $2, broker_rate = $3, description = $4 WHERE currency = $1`,
		r.Currency, r.Rate, r.BrokerRate, r.Description))
}

// ---- payment gateways ----

func (s *Store) ListGateways(ctx context.Context, includeDisabled bool) ([]models.PaymentGateway, error) {
	return many[models.PaymentGateway](ctx, s.Pool,
		`SELECT * FROM payment_gateways WHERE enabled OR $1 ORDER BY payment_type, gateway`, includeDisabled)
}

func checkGateway(g *models.PaymentGateway) error {
	if g.Provider == "" {
		g.Provider = "manual"
	}
	if strings.TrimSpace(g.Gateway) == "" {
		return invalid("Gateway name is required.")
	}
	if !validCurrency(g.PaymentType) {
		return invalid("Payment type must be USD or USDT.")
	}
	if g.Provider != "manual" && g.Provider != "waafi" {
		return invalid("Provider must be manual or waafi.")
	}
	if g.Provider == "waafi" && g.PaymentType != "USD" {
		return invalid("WaafiPay collects mobile money, so the gateway currency must be USD.")
	}
	return nil
}

func (s *Store) CreateGateway(ctx context.Context, g models.PaymentGateway) (models.PaymentGateway, error) {
	if err := checkGateway(&g); err != nil {
		return g, err
	}
	return one[models.PaymentGateway](ctx, s.Pool, `
		INSERT INTO payment_gateways (gateway, logo, number, manual_script, payment_type, enabled, provider)
		VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
		g.Gateway, g.Logo, g.Number, g.ManualScript, g.PaymentType, g.Enabled, g.Provider)
}

func (s *Store) UpdateGateway(ctx context.Context, g models.PaymentGateway) (models.PaymentGateway, error) {
	if err := checkGateway(&g); err != nil {
		return g, err
	}
	return one[models.PaymentGateway](ctx, s.Pool, `
		UPDATE payment_gateways SET gateway = $2, logo = $3, number = $4, manual_script = $5,
			payment_type = $6, enabled = $7, provider = $8
		WHERE id = $1 RETURNING *`,
		g.ID, g.Gateway, g.Logo, g.Number, g.ManualScript, g.PaymentType, g.Enabled, g.Provider)
}

func (s *Store) DeleteGateway(ctx context.Context, id int64) error {
	return affected(s.Pool.Exec(ctx, `DELETE FROM payment_gateways WHERE id = $1`, id))
}
