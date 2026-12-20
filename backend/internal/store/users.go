package store

import (
	"context"
	"strings"
	"time"

	"bitplus/internal/models"
)

const (
	maxFailedLogins = 5
	lockDuration    = 15 * time.Minute
)

// NormalizePhone strips "+" and whitespace, the same cleaning the old API did,
// and rejects anything that is not a plausible phone number.
func NormalizePhone(s string) (string, error) {
	s = strings.NewReplacer("+", "", " ", "", "-", "").Replace(strings.TrimSpace(s))
	if len(s) < 6 || len(s) > 15 {
		return "", invalid("A valid phone number is required.")
	}
	for _, r := range s {
		if r < '0' || r > '9' {
			return "", invalid("A valid phone number is required.")
		}
	}
	return s, nil
}

func isEdahab(phone string) bool {
	for _, p := range []string{"25262", "062", "62"} {
		if strings.HasPrefix(phone, p) {
			return true
		}
	}
	return false
}

type NewUser struct {
	Phone, PinHash, FullName, Role string
}

func (s *Store) CreateUser(ctx context.Context, in NewUser) (models.User, error) {
	var evc, edahab string
	if in.Role == models.RoleCustomer {
		if isEdahab(in.Phone) {
			edahab = in.Phone
		} else {
			evc = in.Phone
		}
	}
	return one[models.User](ctx, s.Pool, `
		INSERT INTO users (phone, pin_hash, full_name, email, role, evc_number, edahab_number)
		VALUES ($1, $2, $3, $4, $5, $6, $7) RETURNING *`,
		in.Phone, in.PinHash, in.FullName, in.Phone+"@bitplus.so", in.Role, evc, edahab)
}

func (s *Store) UserExists(ctx context.Context, phone string) (bool, error) {
	var exists bool
	err := s.Pool.QueryRow(ctx, `SELECT EXISTS (SELECT 1 FROM users WHERE phone = $1)`, phone).Scan(&exists)
	return exists, err
}

func (s *Store) UserByPhone(ctx context.Context, phone string) (models.User, error) {
	return one[models.User](ctx, s.Pool, `SELECT * FROM users WHERE phone = $1`, phone)
}

func (s *Store) UserByID(ctx context.Context, id int64) (models.User, error) {
	return one[models.User](ctx, s.Pool, `SELECT * FROM users WHERE id = $1`, id)
}

func (s *Store) ListUsers(ctx context.Context) ([]models.User, error) {
	return many[models.User](ctx, s.Pool, `SELECT * FROM users ORDER BY id DESC LIMIT 500`)
}

// RecordLoginFailure counts a wrong PIN and locks the account for a while
// after too many in a row. A PIN is short, so this is the brute-force guard.
func (s *Store) RecordLoginFailure(ctx context.Context, u models.User) error {
	fails := u.FailedLogins + 1
	if u.LockedUntil != nil && u.LockedUntil.Before(time.Now()) {
		fails = 1 // previous lock expired: start a fresh count
	}
	var lock *time.Time
	if fails >= maxFailedLogins {
		t := time.Now().Add(lockDuration)
		lock = &t
	}
	_, err := s.Pool.Exec(ctx, `UPDATE users SET failed_logins = $2, locked_until = $3 WHERE id = $1`, u.ID, fails, lock)
	return err
}

func (s *Store) ResetLoginFailures(ctx context.Context, id int64) error {
	_, err := s.Pool.Exec(ctx, `UPDATE users SET failed_logins = 0, locked_until = NULL WHERE id = $1`, id)
	return err
}

// ProfileUpdate fields are optional; nil leaves the column unchanged.
type ProfileUpdate struct {
	FullName          *string `json:"full_name"`
	Email             *string `json:"email"`
	Gender            *string `json:"gender"`
	Bio               *string `json:"bio"`
	ProfileImage      *string `json:"profile_image"`
	EVCNumber         *string `json:"evc_number"`
	EdahabNumber      *string `json:"edahab_number"`
	USDTToken         *string `json:"usdt_token"`
	SalaamAccount     *string `json:"salaam_account"`
	DahabshiilAccount *string `json:"dahabshiil_account"`
}

func (s *Store) UpdateProfile(ctx context.Context, id int64, in ProfileUpdate) (models.User, error) {
	if in.FullName != nil && strings.TrimSpace(*in.FullName) == "" {
		return models.User{}, invalid("Full name cannot be empty.")
	}
	return one[models.User](ctx, s.Pool, `
		UPDATE users SET
			full_name          = COALESCE($2, full_name),
			email              = COALESCE($3, email),
			gender             = COALESCE($4, gender),
			bio                = COALESCE($5, bio),
			profile_image      = COALESCE($6, profile_image),
			evc_number         = COALESCE($7, evc_number),
			edahab_number      = COALESCE($8, edahab_number),
			usdt_token         = COALESCE($9, usdt_token),
			salaam_account     = COALESCE($10, salaam_account),
			dahabshiil_account = COALESCE($11, dahabshiil_account),
			updated_at         = now()
		WHERE id = $1 RETURNING *`,
		id, in.FullName, in.Email, in.Gender, in.Bio, in.ProfileImage, in.EVCNumber,
		in.EdahabNumber, in.USDTToken, in.SalaamAccount, in.DahabshiilAccount)
}

func (s *Store) SetFCMToken(ctx context.Context, id int64, token string) error {
	return affected(s.Pool.Exec(ctx, `UPDATE users SET fcm_token = $2, updated_at = now() WHERE id = $1`, id, token))
}

func (s *Store) SetUserEnabled(ctx context.Context, id int64, enabled bool) error {
	return affected(s.Pool.Exec(ctx, `UPDATE users SET enabled = $2, updated_at = now() WHERE id = $1`, id, enabled))
}

// EnsureAdmin creates the bootstrap admin on first start; it never changes
// an existing user.
func (s *Store) EnsureAdmin(ctx context.Context, phone, pinHash, name string) error {
	_, err := s.Pool.Exec(ctx, `
		INSERT INTO users (phone, pin_hash, full_name, email, role)
		VALUES ($1, $2, $3, $4, 'admin') ON CONFLICT (phone) DO NOTHING`,
		phone, pinHash, name, phone+"@bitplus.so")
	return err
}

// SetAPIKeys stores the mobile app's API credentials. The key is kept once
// assigned; the secret (stored only as a hash) is replaced on every login.
func (s *Store) SetAPIKeys(ctx context.Context, id int64, apiKey, secretHash string) (string, error) {
	var key string
	err := s.Pool.QueryRow(ctx, `
		UPDATE users SET api_key = COALESCE(api_key, $2), api_secret_hash = $3 WHERE id = $1
		RETURNING api_key`, id, apiKey, secretHash).Scan(&key)
	return key, mapErr(err)
}

func (s *Store) UserByAPIKey(ctx context.Context, apiKey string) (models.User, error) {
	return one[models.User](ctx, s.Pool, `SELECT * FROM users WHERE api_key = $1`, apiKey)
}
