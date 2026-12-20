// Package models holds the row types shared by the store and the API.
// Every struct mirrors exactly the columns its query returns (db tags).
package models

import (
	"time"

	"github.com/shopspring/decimal"
)

const (
	RoleCustomer = "customer"
	RoleAdmin    = "admin"
)

const (
	StatusPending             = "Pending"
	StatusPaymentVerification = "Payment Verification"
	StatusProcessing          = "Processing"
	StatusCompleted           = "Completed"
	StatusFailed              = "Failed"
	StatusCanceled            = "Canceled"
)

const (
	TypeDeposit  = "Deposit"
	TypeWithdraw = "Withdraw"
)

type User struct {
	ID                int64      `db:"id" json:"id"`
	Phone             string     `db:"phone" json:"phone"`
	PinHash           string     `db:"pin_hash" json:"-"`
	FullName          string     `db:"full_name" json:"full_name"`
	Email             string     `db:"email" json:"email"`
	Role              string     `db:"role" json:"role"`
	Enabled           bool       `db:"enabled" json:"enabled"`
	Gender            string     `db:"gender" json:"gender"`
	Bio               string     `db:"bio" json:"bio"`
	ProfileImage      string     `db:"profile_image" json:"profile_image"`
	FCMToken          string     `db:"fcm_token" json:"-"`
	EVCNumber         string     `db:"evc_number" json:"evc_number"`
	EdahabNumber      string     `db:"edahab_number" json:"edahab_number"`
	USDTToken         string     `db:"usdt_token" json:"usdt_token"`
	SalaamAccount     string     `db:"salaam_account" json:"salaam_account"`
	DahabshiilAccount string     `db:"dahabshiil_account" json:"dahabshiil_account"`
	FailedLogins      int        `db:"failed_logins" json:"-"`
	LockedUntil       *time.Time `db:"locked_until" json:"-"`
	APIKey            *string    `db:"api_key" json:"-"`
	APISecretHash     string     `db:"api_secret_hash" json:"-"`
	CreatedAt         time.Time  `db:"created_at" json:"created_at"`
	UpdatedAt         time.Time  `db:"updated_at" json:"updated_at"`
}

func (u User) IsAdmin() bool { return u.Role == RoleAdmin }

type Config struct {
	AppTitle                string `db:"app_title" json:"app_title"`
	AppSubtitle             string `db:"app_subtitle" json:"app_subtitle"`
	AppVersion              string `db:"app_version" json:"app_version"`
	SalaamAccountNumber     string `db:"salaam_account_number" json:"salaam_account_number"`
	EVCNumber               string `db:"evc_number" json:"evc_number"`
	MerchantUID             string `db:"merchantuid" json:"merchantuid"`
	APIUserID               string `db:"apiuserid" json:"apiuserid"`
	APIKey                  string `db:"apikey" json:"apikey"`
	DahabshiilAccountNumber string `db:"dahabshiil_account_number" json:"dahabshiil_account_number"`
	EdahabNumber            string `db:"edahab_number" json:"edahab_number"`
	USDTToken               string `db:"usdt_token" json:"usdt_token"`
	Network                 string `db:"network" json:"network"`
	NotificationEmail       string `db:"notification_email" json:"notification_email"`
	ContactNumber           string `db:"contact_number" json:"contact_number"`
}

// Public strips the merchant credentials and internal addresses before the
// config is handed to unauthenticated clients.
func (c Config) Public() Config {
	c.MerchantUID, c.APIUserID, c.APIKey, c.NotificationEmail = "", "", "", ""
	return c
}

type ExchangeRate struct {
	Currency    string          `db:"currency" json:"currency"`
	Rate        decimal.Decimal `db:"rate" json:"rate"`
	BrokerRate  decimal.Decimal `db:"broker_rate" json:"broker_rate"`
	Description string          `db:"description" json:"description"`
}

type PaymentGateway struct {
	ID           int64  `db:"id" json:"id"`
	Gateway      string `db:"gateway" json:"gateway"`
	Logo         string `db:"logo" json:"logo"`
	Number       string `db:"number" json:"number"`
	ManualScript string `db:"manual_script" json:"manual_script"`
	PaymentType  string `db:"payment_type" json:"payment_type"`
	Enabled      bool   `db:"enabled" json:"enabled"`
	Provider     string `db:"provider" json:"provider"` // manual | waafi
}

// Payment is one attempt to collect a customer's payment through a provider.
type Payment struct {
	ID                    int64           `db:"id" json:"id"`
	BitTransactionID      int64           `db:"bit_transaction_id" json:"bit_transaction_id"`
	Provider              string          `db:"provider" json:"provider"`
	ReferenceID           string          `db:"reference_id" json:"reference_id"`
	PayerAccount          string          `db:"payer_account" json:"payer_account"`
	Amount                decimal.Decimal `db:"amount" json:"amount"`
	Currency              string          `db:"currency" json:"currency"`
	State                 string          `db:"state" json:"state"`
	ProviderTransactionID string          `db:"provider_transaction_id" json:"provider_transaction_id"`
	ResponseCode          string          `db:"response_code" json:"response_code"`
	Message               string          `db:"message" json:"message"`
	ResolvedBy            *int64          `db:"resolved_by" json:"resolved_by"`
	CreatedAt             time.Time       `db:"created_at" json:"created_at"`
	UpdatedAt             time.Time       `db:"updated_at" json:"updated_at"`
}

type Account struct {
	ID            int64           `db:"id" json:"id"`
	Name          string          `db:"name" json:"name"`
	AccountName   string          `db:"account_name" json:"account_name"`
	AccountType   string          `db:"account_type" json:"account_type"`
	AccountNumber string          `db:"account_number" json:"account_number"`
	Currency      string          `db:"currency" json:"currency"`
	Network       string          `db:"network" json:"network"`
	Status        string          `db:"status" json:"status"`
	Balance       decimal.Decimal `db:"balance" json:"balance"`
	CreatedAt     time.Time       `db:"created_at" json:"created_at"`
}

type AccountTransaction struct {
	ID               int64           `db:"id" json:"id"`
	Code             string          `db:"code" json:"code"`
	AccountID        int64           `db:"account_id" json:"account_id"`
	AccountName      string          `db:"account_name" json:"account_name"` // joined
	Type             string          `db:"type" json:"type"`
	Amount           decimal.Decimal `db:"amount" json:"amount"`
	Balance          decimal.Decimal `db:"balance" json:"balance"`
	NewBalance       decimal.Decimal `db:"new_balance" json:"new_balance"`
	Remarks          string          `db:"remarks" json:"remarks"`
	BitTransactionID *int64          `db:"bit_transaction_id" json:"bit_transaction_id"`
	ReversesID       *int64          `db:"reverses_id" json:"reverses_id"`
	CanceledAt       *time.Time      `db:"canceled_at" json:"canceled_at"`
	CreatedBy        *int64          `db:"created_by" json:"created_by"`
	CreatedAt        time.Time       `db:"created_at" json:"created_at"`
}

type LedgerEntry struct {
	ID                   int64           `db:"id" json:"id"`
	AccountTransactionID int64           `db:"account_transaction_id" json:"account_transaction_id"`
	TransactionCode      string          `db:"transaction_code" json:"transaction_code"` // joined
	AccountID            int64           `db:"account_id" json:"account_id"`
	AccountName          string          `db:"account_name" json:"account_name"` // joined
	Debit                decimal.Decimal `db:"debit" json:"debit"`
	Credit               decimal.Decimal `db:"credit" json:"credit"`
	Balance              decimal.Decimal `db:"balance" json:"balance"`
	Remarks              string          `db:"remarks" json:"remarks"`
	CreatedAt            time.Time       `db:"created_at" json:"created_at"`
}

type BitTransaction struct {
	ID               int64           `db:"id" json:"id"`
	Code             string          `db:"code" json:"code"`
	UserID           int64           `db:"user_id" json:"user_id"`
	FullName         string          `db:"full_name" json:"full_name"`
	Number           string          `db:"number" json:"number"`
	FromExchange     string          `db:"from_exchange" json:"from_exchange"`
	ToExchange       string          `db:"to_exchange" json:"to_exchange"`
	Amount           decimal.Decimal `db:"amount" json:"amount"`
	Rate             decimal.Decimal `db:"rate" json:"rate"`
	BrokerRate       decimal.Decimal `db:"broker_rate" json:"broker_rate"`
	ServiceFee       decimal.Decimal `db:"service_fee" json:"service_fee"`
	BrokerFee        decimal.Decimal `db:"broker_fee" json:"broker_fee"`
	Balance          decimal.Decimal `db:"balance" json:"balance"`
	FromName         string          `db:"from_name" json:"from_name"`
	FromNumber       string          `db:"from_number" json:"from_number"`
	FromNetwork      string          `db:"from_network" json:"from_network"`
	ToName           string          `db:"to_name" json:"to_name"`
	ToNumber         string          `db:"to_number" json:"to_number"`
	ToNetwork        string          `db:"to_network" json:"to_network"`
	PaymentGatewayID *int64          `db:"payment_gateway_id" json:"payment_gateway_id"`
	GatewayName      string          `db:"gateway_name" json:"gateway_name"`
	GatewayNumber    string          `db:"gateway_number" json:"gateway_number"`
	ManualScript     string          `db:"manual_script" json:"manual_script"`
	Logo             string          `db:"logo" json:"logo"`
	PaymentType      string          `db:"payment_type" json:"payment_type"`
	ExchangeStatus   string          `db:"exchange_status" json:"exchange_status"`
	CreatedAt        time.Time       `db:"created_at" json:"created_at"`
	UpdatedAt        time.Time       `db:"updated_at" json:"updated_at"`
}

type History struct {
	ID                int64     `db:"id" json:"id"`
	TransactionID     int64     `db:"transaction_id" json:"transaction_id"`
	PreviousStatus    string    `db:"previous_status" json:"previous_status"`
	Status            string    `db:"status" json:"status"`
	SendNotification  bool      `db:"send_notification" json:"send_notification"`
	NotificationTitle string    `db:"notification_title" json:"notification_title"`
	NotificationText  string    `db:"notification_text" json:"notification_text"`
	CreatedBy         *int64    `db:"created_by" json:"created_by"`
	CreatedAt         time.Time `db:"created_at" json:"created_at"`
	Seen              bool      `db:"seen" json:"seen"`
}

// HistoryDoc is a history entry joined with the transaction fields the
// Frappe "Bit Transaction History" document carried.
type HistoryDoc struct {
	History
	Code     string          `db:"code"`
	UserID   int64           `db:"user_id"`
	Number   string          `db:"number"`
	ToName   string          `db:"to_name"`
	ToNumber string          `db:"to_number"`
	Amount   decimal.Decimal `db:"amount"`
}

type Notification struct {
	ID            int64     `db:"id" json:"id"`
	UserID        int64     `db:"user_id" json:"user_id"`
	TransactionID *int64    `db:"transaction_id" json:"transaction_id"`
	Title         string    `db:"title" json:"title"`
	Body          string    `db:"body" json:"body"`
	Seen          bool      `db:"seen" json:"seen"`
	CreatedAt     time.Time `db:"created_at" json:"created_at"`
}

// AdminNotification adds who a notification was sent to, for the admin hub.
type AdminNotification struct {
	Notification
	FullName string `db:"full_name" json:"full_name"`
	Phone    string `db:"phone" json:"phone"`
}

// ChartPoint is one bucket of a dashboard time series.
type ChartPoint struct {
	Day   time.Time       `db:"day" json:"day"`
	Value decimal.Decimal `db:"value" json:"value"`
}

type Charts struct {
	Transactions []ChartPoint `json:"transactions"`  // count per day, last 7 days
	BrokerProfit []ChartPoint `json:"broker_profit"` // broker deposits per week, last 5 weeks
	Customers    []ChartPoint `json:"customers"`     // sign-ups per day, last 30 days
}

type Stats struct {
	TotalUsers          int64           `db:"total_users" json:"total_users"`
	TotalAccounts       int64           `db:"total_accounts" json:"total_accounts"`
	TotalTransactions   int64           `db:"total_transactions" json:"total_transactions"`
	Pending             int64           `db:"pending" json:"pending"`
	PaymentVerification int64           `db:"payment_verification" json:"payment_verification"`
	Processing          int64           `db:"processing" json:"processing"`
	Completed           int64           `db:"completed" json:"completed"`
	TotalExchanged      decimal.Decimal `db:"total_exchanged" json:"total_exchanged"`
	ServiceFees         decimal.Decimal `db:"service_fees" json:"service_fees"`
	BrokerProfit        decimal.Decimal `db:"broker_profit" json:"broker_profit"`
}
