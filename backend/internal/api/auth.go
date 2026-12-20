package api

import (
	"crypto/rand"
	"crypto/sha256"
	"crypto/subtle"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"net/http"
	"strconv"
	"strings"
	"time"

	"github.com/gin-gonic/gin"
	"github.com/golang-jwt/jwt/v5"
	"golang.org/x/crypto/bcrypt"

	"bitplus/internal/models"
	"bitplus/internal/store"
)

const invalidCredentials = "Invalid credentials. Please check your number or password."

func hashPin(pin string) (string, error) {
	if len(pin) < 4 || len(pin) > 64 {
		return "", store.ValidationError("PIN must be between 4 and 64 characters.")
	}
	h, err := bcrypt.GenerateFromPassword([]byte(pin), bcrypt.DefaultCost)
	return string(h), err
}

// HashPin is exported for bootstrapping the admin user at startup.
func HashPin(pin string) (string, error) { return hashPin(pin) }

func (s *Server) issueToken(u models.User) (string, error) {
	now := time.Now()
	ttl := s.cfg.TokenTTL
	if !u.IsAdmin() {
		ttl = s.cfg.CustomerTokenTTL
	}
	return jwt.NewWithClaims(jwt.SigningMethodHS256, jwt.RegisteredClaims{
		Subject:   strconv.FormatInt(u.ID, 10),
		IssuedAt:  jwt.NewNumericDate(now),
		ExpiresAt: jwt.NewNumericDate(now.Add(ttl)),
	}).SignedString([]byte(s.cfg.JWTSecret))
}

var errUnauthenticated = errors.New("unauthenticated")

// authenticate identifies the caller and loads the user on every request, so
// disabling a user takes effect immediately. Accepted credentials:
//
//	Authorization: Bearer <jwt>             admin hub and new clients
//	Authorization: token <key>:<secret>     Frappe-style, used by the mobile app
//	Authorization: Basic base64(key:secret) Frappe's alternative form
//	Cookie: sid=<jwt>                       the "sid" returned by the Frappe-style login
func (s *Server) authenticate(c *gin.Context) (models.User, error) {
	var u models.User
	var err error
	scheme, cred, _ := strings.Cut(c.GetHeader("Authorization"), " ")
	switch strings.ToLower(scheme) {
	case "bearer":
		u, err = s.userFromJWT(c, cred)
	case "token":
		u, err = s.userFromAPIKey(c, cred)
	case "basic":
		raw, decErr := base64.StdEncoding.DecodeString(cred)
		if decErr != nil {
			return u, errUnauthenticated
		}
		u, err = s.userFromAPIKey(c, string(raw))
	default:
		sid, cookieErr := c.Cookie("sid")
		if cookieErr != nil {
			return u, errUnauthenticated
		}
		u, err = s.userFromJWT(c, sid)
	}
	if errors.Is(err, store.ErrNotFound) || (err == nil && !u.Enabled) {
		return u, errUnauthenticated
	}
	return u, err
}

func (s *Server) userFromJWT(c *gin.Context, raw string) (models.User, error) {
	var claims jwt.RegisteredClaims
	_, err := jwt.ParseWithClaims(raw, &claims, func(*jwt.Token) (any, error) {
		return []byte(s.cfg.JWTSecret), nil
	}, jwt.WithValidMethods([]string{"HS256"}), jwt.WithExpirationRequired())
	if err != nil {
		return models.User{}, errUnauthenticated
	}
	id, _ := strconv.ParseInt(claims.Subject, 10, 64)
	return s.store.UserByID(c, id)
}

func randomHex(bytes int) (string, error) {
	b := make([]byte, bytes)
	_, err := rand.Read(b)
	return hex.EncodeToString(b), err
}

func hashSecret(secret string) string {
	sum := sha256.Sum256([]byte(secret))
	return hex.EncodeToString(sum[:])
}

func (s *Server) userFromAPIKey(c *gin.Context, cred string) (models.User, error) {
	key, secret, found := strings.Cut(cred, ":")
	if !found || key == "" || secret == "" {
		return models.User{}, errUnauthenticated
	}
	u, err := s.store.UserByAPIKey(c, key)
	if err != nil {
		return u, err
	}
	if u.APISecretHash == "" || subtle.ConstantTimeCompare([]byte(hashSecret(secret)), []byte(u.APISecretHash)) != 1 {
		return u, errUnauthenticated
	}
	return u, nil
}

func (s *Server) requireAuth(c *gin.Context) {
	u, err := s.authenticate(c)
	if errors.Is(err, errUnauthenticated) {
		msg(c, http.StatusUnauthorized, "User not logged in.")
		return
	}
	if err != nil {
		fail(c, err)
		return
	}
	c.Set("user", u)
	c.Next()
}

func (s *Server) requireAdmin(c *gin.Context) {
	if !currentUser(c).IsAdmin() {
		msg(c, http.StatusForbidden, "Admin access required.")
		return
	}
	c.Next()
}

func (s *Server) checkIfExist(c *gin.Context) {
	var in struct {
		Usr string `json:"usr"`
	}
	if !bind(c, &in) {
		return
	}
	phone, err := store.NormalizePhone(in.Usr)
	if err != nil {
		fail(c, err)
		return
	}
	exists, err := s.store.UserExists(c, phone)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"exist": exists})
}

func (s *Server) register(c *gin.Context) {
	var in struct {
		MobileNo string `json:"mobile_no"`
		Pin      string `json:"pin"`
		FullName string `json:"full_name"`
	}
	if !bind(c, &in) {
		return
	}
	phone, err := store.NormalizePhone(in.MobileNo)
	if err != nil {
		fail(c, err)
		return
	}
	in.FullName = strings.Join(strings.Fields(in.FullName), " ")
	if in.FullName == "" {
		msg(c, http.StatusBadRequest, "Full name is required.")
		return
	}
	hash, err := hashPin(in.Pin)
	if err != nil {
		fail(c, err)
		return
	}
	// Every self-registered account is a plain customer. (The old API also
	// granted "System Manager" here; that is intentionally not carried over.)
	u, err := s.store.CreateUser(c, store.NewUser{Phone: phone, PinHash: hash, FullName: in.FullName, Role: models.RoleCustomer})
	if errors.Is(err, store.ErrConflict) {
		msg(c, http.StatusConflict, "A user with this phone number already exists.")
		return
	}
	if err != nil {
		fail(c, err)
		return
	}
	s.respondWithToken(c, u)
}

// checkCredentials verifies a phone number and PIN. On failure it returns the
// HTTP status and message to report; unexpected errors come back as err.
func (s *Server) checkCredentials(c *gin.Context, usr, pwd string) (u models.User, status int, message string, err error) {
	if usr == "" || pwd == "" {
		return u, http.StatusBadRequest, "Phone number and password are required.", nil
	}
	phone, perr := store.NormalizePhone(usr)
	if perr != nil {
		return u, http.StatusUnauthorized, invalidCredentials, nil
	}
	u, err = s.store.UserByPhone(c, phone)
	if errors.Is(err, store.ErrNotFound) {
		return u, http.StatusUnauthorized, invalidCredentials, nil
	}
	if err != nil {
		return u, 0, "", err
	}
	if u.LockedUntil != nil && u.LockedUntil.After(time.Now()) {
		return u, http.StatusTooManyRequests, "Too many failed attempts. Please try again in a few minutes.", nil
	}
	if bcrypt.CompareHashAndPassword([]byte(u.PinHash), []byte(pwd)) != nil {
		if err = s.store.RecordLoginFailure(c, u); err != nil {
			return u, 0, "", err
		}
		return u, http.StatusUnauthorized, invalidCredentials, nil
	}
	if !u.Enabled {
		return u, http.StatusForbidden, "This account is disabled. Please contact support.", nil
	}
	return u, http.StatusOK, "", s.store.ResetLoginFailures(c, u.ID)
}

func (s *Server) login(c *gin.Context) {
	var in struct {
		Usr string `json:"usr"`
		Pwd string `json:"pwd"`
	}
	if !bind(c, &in) {
		return
	}
	u, status, message, err := s.checkCredentials(c, in.Usr, in.Pwd)
	if err != nil {
		fail(c, err)
		return
	}
	if status != http.StatusOK {
		msg(c, status, message)
		return
	}
	s.respondWithToken(c, u)
}

func (s *Server) respondWithToken(c *gin.Context, u models.User) {
	token, err := s.issueToken(u)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"token": token, "user": u})
}

// logout exists for API parity. Tokens are stateless: the client logs out by
// discarding its token.
func (s *Server) logout(c *gin.Context) {
	ok(c, gin.H{"message": "Logout successful"})
}
