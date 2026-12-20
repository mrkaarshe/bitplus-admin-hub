// Package api is the HTTP layer: routing, authentication and JSON handlers.
package api

import (
	"errors"
	"log"
	"net/http"
	"strconv"

	"github.com/gin-gonic/gin"

	"bitplus/internal/config"
	"bitplus/internal/models"
	"bitplus/internal/notify"
	"bitplus/internal/store"
	"bitplus/internal/waafi"
)

type Server struct {
	cfg    config.Config
	store  *store.Store
	notify *notify.Notifier
	waafi  *waafi.Client
}

func New(cfg config.Config, st *store.Store, n *notify.Notifier) *Server {
	return &Server{cfg: cfg, store: st, notify: n, waafi: waafi.New(cfg.WaafiURL)}
}

func (s *Server) Router() *gin.Engine {
	r := gin.New()
	r.Use(gin.Logger(), gin.Recovery(), s.cors())

	v1 := r.Group("/api/v1")
	v1.GET("/health", func(c *gin.Context) { ok(c, gin.H{"status": "ok"}) })
	v1.GET("/config", s.publicConfig)
	v1.GET("/rates", s.listRates)
	v1.GET("/gateways", s.listGateways)
	v1.POST("/auth/check", s.checkIfExist)
	v1.POST("/auth/register", s.register)
	v1.POST("/auth/login", s.login)

	auth := v1.Group("", s.requireAuth)
	auth.POST("/auth/logout", s.logout)
	auth.GET("/me", s.me)
	auth.PUT("/me", s.updateMe)
	auth.PUT("/me/fcm-token", s.updateFCMToken)
	auth.GET("/transactions", s.myTransactions)
	auth.POST("/transactions", s.createTransaction)
	auth.GET("/transactions/:id", s.getTransaction)
	auth.POST("/transactions/:id/status", s.changeStatus)
	auth.POST("/transactions/:id/pay", s.payTransaction)
	auth.GET("/notifications", s.listNotifications)
	auth.POST("/notifications/seen", s.markNotificationsSeen)
	auth.POST("/notifications/:id/seen", s.markNotificationsSeen)

	admin := auth.Group("/admin", s.requireAdmin)
	admin.GET("/stats", s.stats)
	admin.GET("/charts", s.charts)
	admin.POST("/payments/:id/resolve", s.resolvePayment)
	admin.GET("/notifications", s.allNotifications)
	admin.POST("/notifications", s.sendNotification)
	admin.GET("/transactions", s.allTransactions)
	admin.GET("/users", s.listUsers)
	admin.PUT("/users/:id/enabled", s.setUserEnabled)
	admin.GET("/config", s.adminConfig)
	admin.PUT("/config", s.updateConfig)
	admin.PUT("/rates/:currency", s.updateRate)
	admin.GET("/gateways", s.adminGateways)
	admin.POST("/gateways", s.createGateway)
	admin.PUT("/gateways/:id", s.updateGateway)
	admin.DELETE("/gateways/:id", s.deleteGateway)
	admin.GET("/accounts", s.listAccounts)
	admin.POST("/accounts", s.createAccount)
	admin.PUT("/accounts/:id/status", s.setAccountStatus)
	admin.GET("/account-transactions", s.listAccountTransactions)
	admin.POST("/account-transactions", s.createAccountTransaction)
	admin.POST("/account-transactions/:id/cancel", s.cancelAccountTransaction)
	admin.GET("/ledger", s.listLedger)

	// Frappe-compatible endpoints used by the mobile app.
	s.frappeRoutes(r)

	r.NoRoute(func(c *gin.Context) { fail(c, store.ErrNotFound) })
	return r
}

// cors allows browser clients on other origins. Auth is a bearer header, not
// a cookie, so a permissive origin does not expose sessions.
func (s *Server) cors() gin.HandlerFunc {
	return func(c *gin.Context) {
		c.Header("Access-Control-Allow-Origin", s.cfg.CORSOrigin)
		c.Header("Access-Control-Allow-Headers", "Authorization, Content-Type")
		c.Header("Access-Control-Allow-Methods", "GET, POST, PUT, DELETE, OPTIONS")
		if c.Request.Method == http.MethodOptions {
			c.AbortWithStatus(http.StatusNoContent)
			return
		}
		c.Next()
	}
}

// ---- response helpers ----

func ok(c *gin.Context, data any) {
	c.JSON(http.StatusOK, gin.H{"success": true, "data": data})
}

func msg(c *gin.Context, status int, message string) {
	c.AbortWithStatusJSON(status, gin.H{"success": false, "message": message})
}

// fail maps store errors to HTTP statuses. Unknown errors are logged and
// hidden from the client.
func fail(c *gin.Context, err error) {
	var v store.ValidationError
	switch {
	case errors.As(err, &v):
		msg(c, http.StatusBadRequest, v.Error())
	case errors.Is(err, store.ErrNotFound):
		msg(c, http.StatusNotFound, "Not found.")
	case errors.Is(err, store.ErrConflict):
		msg(c, http.StatusConflict, "A record with these details already exists.")
	default:
		log.Printf("api: %s %s: %v", c.Request.Method, c.Request.URL.Path, err)
		msg(c, http.StatusInternalServerError, "An unexpected error occurred. Please try again later.")
	}
}

// bind decodes the JSON body, answering 400 itself when it is malformed.
func bind(c *gin.Context, dst any) bool {
	if err := c.ShouldBindJSON(dst); err != nil {
		msg(c, http.StatusBadRequest, "Invalid request body.")
		return false
	}
	return true
}

func idParam(c *gin.Context) (int64, bool) {
	id, err := strconv.ParseInt(c.Param("id"), 10, 64)
	if err != nil || id <= 0 {
		msg(c, http.StatusBadRequest, "Invalid id.")
		return 0, false
	}
	return id, true
}

func queryID(c *gin.Context, key string) int64 {
	id, _ := strconv.ParseInt(c.Query(key), 10, 64)
	return id
}

func currentUser(c *gin.Context) models.User {
	return c.MustGet("user").(models.User)
}
