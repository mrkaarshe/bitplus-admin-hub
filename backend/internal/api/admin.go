package api

import (
	"context"
	"net/http"

	"github.com/gin-gonic/gin"

	"bitplus/internal/models"
	"bitplus/internal/store"
)

// bg is used for best-effort work that must outlive the request.
var bg = context.Background()

func (s *Server) stats(c *gin.Context) {
	st, err := s.store.Stats(c)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, st)
}

func (s *Server) charts(c *gin.Context) {
	ch, err := s.store.Charts(c)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, ch)
}

// ---- notifications (Bit Notification) ----

func (s *Server) allNotifications(c *gin.Context) {
	list, err := s.store.AllNotifications(c)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, list)
}

// sendNotification stores a message for one customer and pushes it to their phone.
func (s *Server) sendNotification(c *gin.Context) {
	var in struct {
		UserID int64  `json:"user_id"`
		Title  string `json:"title"`
		Body   string `json:"body"`
	}
	if !bind(c, &in) {
		return
	}
	u, err := s.store.UserByID(c, in.UserID)
	if err != nil {
		fail(c, err)
		return
	}
	n, err := s.store.CreateNotification(c, u.ID, in.Title, in.Body)
	if err != nil {
		fail(c, err)
		return
	}
	s.notify.Push(u.FCMToken, n.Title, n.Body)
	ok(c, n)
}

func (s *Server) allTransactions(c *gin.Context) {
	list, err := s.store.AllTransactions(c, c.Query("status"))
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, list)
}

// ---- users ----

func (s *Server) listUsers(c *gin.Context) {
	list, err := s.store.ListUsers(c)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, list)
}

func (s *Server) setUserEnabled(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	var in struct {
		Enabled bool `json:"enabled"`
	}
	if !bind(c, &in) {
		return
	}
	if id == currentUser(c).ID && !in.Enabled {
		msg(c, http.StatusBadRequest, "You cannot disable your own account.")
		return
	}
	if err := s.store.SetUserEnabled(c, id, in.Enabled); err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"id": id, "enabled": in.Enabled})
}

// ---- config, rates, gateways ----

func (s *Server) adminConfig(c *gin.Context) {
	cfg, err := s.store.GetConfig(c)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, cfg)
}

func (s *Server) updateConfig(c *gin.Context) {
	var in models.Config
	if !bind(c, &in) {
		return
	}
	if err := s.store.UpdateConfig(c, in); err != nil {
		fail(c, err)
		return
	}
	ok(c, in)
}

func (s *Server) updateRate(c *gin.Context) {
	var in models.ExchangeRate
	if !bind(c, &in) {
		return
	}
	in.Currency = c.Param("currency")
	if err := s.store.UpdateRate(c, in); err != nil {
		fail(c, err)
		return
	}
	ok(c, in)
}

func (s *Server) adminGateways(c *gin.Context) {
	gws, err := s.store.ListGateways(c, true)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, gws)
}

func (s *Server) createGateway(c *gin.Context) {
	in := models.PaymentGateway{Enabled: true}
	if !bind(c, &in) {
		return
	}
	g, err := s.store.CreateGateway(c, in)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, g)
}

func (s *Server) updateGateway(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	var in models.PaymentGateway
	if !bind(c, &in) {
		return
	}
	in.ID = id
	g, err := s.store.UpdateGateway(c, in)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, g)
}

func (s *Server) deleteGateway(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	if err := s.store.DeleteGateway(c, id); err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"id": id})
}

// ---- accounts and ledger ----

func (s *Server) listAccounts(c *gin.Context) {
	list, err := s.store.ListAccounts(c)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, list)
}

func (s *Server) createAccount(c *gin.Context) {
	var in store.NewAccount
	if !bind(c, &in) {
		return
	}
	a, err := s.store.CreateAccount(c, in)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, a)
}

func (s *Server) setAccountStatus(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	var in struct {
		Status string `json:"status"`
	}
	if !bind(c, &in) {
		return
	}
	if err := s.store.SetAccountStatus(c, id, in.Status); err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"id": id, "status": in.Status})
}

func (s *Server) listAccountTransactions(c *gin.Context) {
	list, err := s.store.ListAccountTransactions(c, queryID(c, "account_id"))
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, list)
}

func (s *Server) createAccountTransaction(c *gin.Context) {
	var in store.NewAccountTransaction
	if !bind(c, &in) {
		return
	}
	t, err := s.store.CreateAccountTransaction(c, in, currentUser(c).ID)
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, t)
}

func (s *Server) cancelAccountTransaction(c *gin.Context) {
	id, valid := idParam(c)
	if !valid {
		return
	}
	if err := s.store.CancelAccountTransaction(c, id, currentUser(c).ID); err != nil {
		fail(c, err)
		return
	}
	ok(c, gin.H{"id": id})
}

func (s *Server) listLedger(c *gin.Context) {
	list, err := s.store.ListLedger(c, queryID(c, "account_id"))
	if err != nil {
		fail(c, err)
		return
	}
	ok(c, list)
}
