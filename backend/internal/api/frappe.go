package api

// Frappe-compatible API for the existing mobile app.
//
// The app was written against the Frappe site, so this file keeps the same
// URLs, parameter names, document field names and response envelopes:
//
//	/api/method/bitplus.api.<name>      → {"message": <result>}
//	/api/resource/<DocType>[/<name>]    → {"data": <doc or list>}
//
// One deliberate difference: on Frappe every registered user was a System
// Manager and could read everything. Here a customer only sees their own
// documents, and merchant credentials are never returned.

import (
	"encoding/json"
	"errors"
	"fmt"
	"log"
	"net/http"
	"sort"
	"strconv"
	"strings"

	"github.com/gin-gonic/gin"
	"github.com/shopspring/decimal"

	"bitplus/internal/models"
	"bitplus/internal/store"
)

type doc = map[string]any

func (s *Server) frappeRoutes(r *gin.Engine) {
	m := r.Group("/api/method")
	guest := map[string]gin.HandlerFunc{
		"check_if_exist": s.fCheckIfExist,
		"register":       s.fRegister,
		"login":          s.fLogin,
		"logout":         s.fLogout,
	}
	authed := map[string]gin.HandlerFunc{
		"me":                s.fMe,
		"my_transactions":   s.fMyTransactions,
		"update_fcm_token":  s.fUpdateFCMToken,
		"send_update_email": s.fSendUpdateEmail,
		"pay_transaction":   s.fPayTransaction,
	}
	for name, h := range guest {
		m.Any("/bitplus.api."+name, h)
	}
	for name, h := range authed {
		m.Any("/bitplus.api."+name, s.frappeAuth, h)
	}

	res := r.Group("/api/resource", s.frappeAuth)
	res.GET("/:doctype", s.fList)
	res.POST("/:doctype", s.fCreate)
	res.GET("/:doctype/:name", s.fGet)
	res.PUT("/:doctype/:name", s.fUpdate)
}

// ---- envelope, errors, arguments ----

func fMessage(c *gin.Context, v any) { c.JSON(http.StatusOK, gin.H{"message": v}) }
func fData(c *gin.Context, v any)    { c.JSON(http.StatusOK, gin.H{"data": v}) }

func fError(c *gin.Context, status int, excType, message string) {
	c.AbortWithStatusJSON(status, gin.H{"exc_type": excType, "exception": message, "message": message})
}

// fFail reports an error with the status codes Frappe uses.
func fFail(c *gin.Context, err error) {
	var v store.ValidationError
	switch {
	case errors.As(err, &v):
		fError(c, http.StatusExpectationFailed, "ValidationError", v.Error())
	case errors.Is(err, store.ErrNotFound):
		fError(c, http.StatusNotFound, "DoesNotExistError", "Document not found")
	case errors.Is(err, store.ErrConflict):
		fError(c, http.StatusConflict, "DuplicateEntryError", "Document already exists")
	default:
		log.Printf("api: %s %s: %v", c.Request.Method, c.Request.URL.Path, err)
		fError(c, http.StatusInternalServerError, "InternalError", "An unexpected error occurred. Please try again later.")
	}
}

func (s *Server) frappeAuth(c *gin.Context) {
	u, err := s.authenticate(c)
	if errors.Is(err, errUnauthenticated) {
		fError(c, http.StatusForbidden, "AuthenticationError", "User not logged in")
		return
	}
	if err != nil {
		fFail(c, err)
		return
	}
	c.Set("user", u)
	c.Next()
}

// fArgs collects request arguments the way Frappe's form_dict does: query
// string first, then a JSON object or form body on top.
func fArgs(c *gin.Context) doc {
	args := doc{}
	for k, v := range c.Request.URL.Query() {
		args[k] = v[0]
	}
	if strings.HasPrefix(c.ContentType(), "application/json") {
		body := doc{}
		dec := json.NewDecoder(c.Request.Body)
		dec.UseNumber()
		if dec.Decode(&body) == nil {
			for k, v := range body {
				args[k] = v
			}
		}
	} else if c.Request.ParseMultipartForm(1<<20) == nil || c.Request.PostForm != nil {
		for k, v := range c.Request.PostForm {
			args[k] = v[0]
		}
	}
	return args
}

func str(args doc, key string) string {
	if v, ok := args[key]; ok && v != nil {
		return strings.TrimSpace(fmt.Sprint(v))
	}
	return ""
}

func strPtr(args doc, key string) *string {
	if _, ok := args[key]; !ok {
		return nil
	}
	v := str(args, key)
	return &v
}

func truthy(v any) bool {
	switch fmt.Sprint(v) {
	case "1", "true", "True":
		return true
	}
	return false
}

// ---- documents (Frappe field names) ----

const frappeTime = "2006-01-02 15:04:05.000000"

func num(d decimal.Decimal) float64 { return d.InexactFloat64() }

func check(b bool) int {
	if b {
		return 1
	}
	return 0
}

// userName is the Frappe User / User Data document name for a phone number.
func userName(phone string) string { return phone + "@bitplus.so" }

func userDataDoc(u models.User) doc {
	return doc{
		"doctype": "User Data", "name": userName(u.Phone), "owner": userName(u.Phone),
		"creation": u.CreatedAt.Format(frappeTime), "modified": u.UpdatedAt.Format(frappeTime), "docstatus": 0,
		"user": userName(u.Phone), "full_name": u.FullName, "email": u.Email, "number": u.Phone,
		"gender": u.Gender, "profile_image": u.ProfileImage, "fcm_token": u.FCMToken, "bio": u.Bio,
		"evc_number": u.EVCNumber, "edahab_number": u.EdahabNumber, "usdt_token": u.USDTToken,
		"salaam_account": u.SalaamAccount, "dahabshiil_account": u.DahabshiilAccount,
	}
}

func txDoc(t models.BitTransaction) doc {
	var gateway any
	if t.PaymentGatewayID != nil {
		gateway = strconv.FormatInt(*t.PaymentGatewayID, 10)
	}
	return doc{
		"doctype": "Bit Transaction", "name": t.Code, "owner": userName(t.Number),
		"creation": t.CreatedAt.Format(frappeTime), "modified": t.UpdatedAt.Format(frappeTime), "docstatus": 0,
		"user": userName(t.Number), "full_name": t.FullName, "number": t.Number,
		"from_exchange": t.FromExchange, "to_exchange": t.ToExchange,
		"amount": num(t.Amount), "rate": num(t.Rate), "broker_rate": num(t.BrokerRate),
		"service_fee": num(t.ServiceFee), "broker_fee": num(t.BrokerFee), "balance": num(t.Balance),
		"from_name": t.FromName, "from_number": t.FromNumber, "from_network": t.FromNetwork,
		"to_name": t.ToName, "to_number": t.ToNumber, "to_network": t.ToNetwork,
		"payment_gateway": gateway, "gateway_number": t.GatewayNumber, "manual_script": t.ManualScript,
		"logo": t.Logo, "payment_type": t.PaymentType, "exchange_status": t.ExchangeStatus,
	}
}

func historyDoc(h models.HistoryDoc) doc {
	return doc{
		"doctype": "Bit Transaction History", "name": fmt.Sprintf("%s-%06d", h.Code, h.ID),
		"creation": h.CreatedAt.Format(frappeTime), "modified": h.CreatedAt.Format(frappeTime), "docstatus": 1,
		"status": h.Status, "transaction": h.Code, "user": userName(h.Number), "number": h.Number,
		"to_name": h.ToName, "to_number": h.ToNumber, "amount": num(h.Amount),
		"send_notification": check(h.SendNotification), "notification_title": h.NotificationTitle,
		"notification_text": h.NotificationText, "seen": check(h.Seen),
	}
}

func rateDoc(r models.ExchangeRate) doc {
	return doc{
		"doctype": "Exchange Rate", "name": r.Currency, "currency": r.Currency,
		"rate": num(r.Rate), "broker_rate": num(r.BrokerRate), "description": r.Description,
	}
}

func gatewayDoc(g models.PaymentGateway) doc {
	return doc{
		"doctype": "Payment Gateway", "name": strconv.FormatInt(g.ID, 10), "gateway": g.Gateway,
		"logo": g.Logo, "number": g.Number, "manual_script": g.ManualScript, "payment_type": g.PaymentType,
		"provider": g.Provider, // "waafi" = call pay_transaction to prompt the customer's phone
	}
}

func notificationDoc(n models.Notification, phone string) doc {
	return doc{
		"doctype": "Bit Notification", "name": strconv.FormatInt(n.ID, 10),
		"creation": n.CreatedAt.Format(frappeTime), "modified": n.CreatedAt.Format(frappeTime),
		"user": userName(phone), "notification_title": n.Title, "notification_text": n.Body, "seen": check(n.Seen),
	}
}

// intField mirrors Frappe "Int" fields: a number when the text is numeric.
func intField(v string) any {
	if n, err := strconv.ParseInt(v, 10, 64); err == nil {
		return n
	}
	return v
}

// configDoc leaves out merchantuid / apiuserid / apikey and the staff e-mail.
func configDoc(cfg models.Config) doc {
	return doc{
		"doctype": "BitPlus Config", "name": "BitPlus Config",
		"app_title": cfg.AppTitle, "app_subtitle": cfg.AppSubtitle, "app_version": cfg.AppVersion,
		"salaam_account_number": intField(cfg.SalaamAccountNumber), "evc_number": intField(cfg.EVCNumber),
		"dahabshiil_account_number": intField(cfg.DahabshiilAccountNumber), "edahab_number": intField(cfg.EdahabNumber),
		"usdt_token": cfg.USDTToken, "network": cfg.Network, "contact_number": cfg.ContactNumber,
	}
}

// ---- /api/method/bitplus.api.* ----

func (s *Server) fCheckIfExist(c *gin.Context) {
	usr := str(fArgs(c), "usr")
	phone, err := store.NormalizePhone(usr)
	if err != nil {
		fMessage(c, gin.H{"status": "error", "message": "Invalid request. A valid phone number is required.", "exist": false})
		return
	}
	exists, err := s.store.UserExists(c, phone)
	if err != nil {
		fFail(c, err)
		return
	}
	message := fmt.Sprintf("No user found with phone number %s. Please proceed with registration.", usr)
	if exists {
		message = fmt.Sprintf("User with phone number %s exists.", usr)
	}
	fMessage(c, gin.H{"status": "success", "message": message, "exist": exists})
}

func (s *Server) fRegister(c *gin.Context) {
	args := fArgs(c)
	failed := func(reason string) {
		fMessage(c, gin.H{"success": false, "message": "Error during registration: " + reason})
	}
	fullName := strings.Join(strings.Fields(str(args, "full_name")), " ")
	if fullName == "" || str(args, "mobile_no") == "" || str(args, "pin") == "" {
		failed("Missing required fields")
		return
	}
	phone, err := store.NormalizePhone(str(args, "mobile_no"))
	if err != nil {
		failed(err.Error())
		return
	}
	hash, err := hashPin(str(args, "pin"))
	if err != nil {
		failed(err.Error())
		return
	}
	u, err := s.store.CreateUser(c, store.NewUser{Phone: phone, PinHash: hash, FullName: fullName, Role: models.RoleCustomer})
	if errors.Is(err, store.ErrConflict) {
		failed("A user with this phone number already exists.")
		return
	}
	if err != nil {
		fFail(c, err)
		return
	}
	fMessage(c, gin.H{"success": true, "message": "User registered successfully", "data": userDataDoc(u)})
}

// fLogin returns a session id plus API keys, issuing a new api_secret on
// every login exactly like the Frappe endpoint did.
func (s *Server) fLogin(c *gin.Context) {
	args := fArgs(c)
	u, status, message, err := s.checkCredentials(c, str(args, "usr"), str(args, "pwd"))
	if err != nil {
		fFail(c, err)
		return
	}
	if status != http.StatusOK {
		fMessage(c, gin.H{"status": "error", "message": message, "success_key": 0})
		return
	}
	newKey, err1 := randomHex(8)
	secret, err2 := randomHex(16)
	sid, err3 := s.issueToken(u)
	if err := errors.Join(err1, err2, err3); err != nil {
		fFail(c, err)
		return
	}
	apiKey, err := s.store.SetAPIKeys(c, u.ID, newKey, hashSecret(secret))
	if err != nil {
		fFail(c, err)
		return
	}
	fMessage(c, gin.H{
		"status": "success", "message": "Authentication successful.", "success_key": 1,
		"sid": sid, "api_key": apiKey, "api_secret": secret,
		"username": u.Phone, "email": userName(u.Phone),
	})
}

func (s *Server) fLogout(c *gin.Context) {
	fMessage(c, gin.H{"success": true, "message": "Logout successful"})
}

func (s *Server) fMe(c *gin.Context) {
	fMessage(c, gin.H{"success": true, "data": userDataDoc(currentUser(c))})
}

func (s *Server) fMyTransactions(c *gin.Context) {
	list, total, err := s.store.UserTransactions(c, currentUser(c).ID)
	if err != nil {
		fFail(c, err)
		return
	}
	docs := make([]doc, 0, len(list))
	for _, t := range list {
		docs = append(docs, txDoc(t))
	}
	fMessage(c, gin.H{"success": true, "data": docs, "total_exchanged": num(total)})
}

func (s *Server) fUpdateFCMToken(c *gin.Context) {
	u, token := currentUser(c), str(fArgs(c), "token")
	if u.FCMToken == token {
		fMessage(c, gin.H{"success": true, "message": "FCM token is already up-to-date."})
		return
	}
	if err := s.store.SetFCMToken(c, u.ID, token); err != nil {
		fFail(c, err)
		return
	}
	fMessage(c, gin.H{"success": true, "message": "FCM token updated successfully."})
}

// fSendUpdateEmail keeps the old endpoint working for the app but closes the
// open relay: it needs a login and only ever mails the configured staff address.
func (s *Server) fSendUpdateEmail(c *gin.Context) {
	args := fArgs(c)
	cfg, err := s.store.GetConfig(c)
	if err != nil {
		fFail(c, err)
		return
	}
	s.notify.Email(cfg.NotificationEmail, str(args, "subject"), str(args, "message"))
	fMessage(c, gin.H{"success": true, "message": "Email sent successfully."})
}

// ---- /api/resource ----

// fDocs loads the documents of a doctype that the current user may see.
func (s *Server) fDocs(c *gin.Context, doctype string) ([]doc, error) {
	u := currentUser(c)
	owner := u.ID // 0 = everyone, for admins
	if u.IsAdmin() {
		owner = 0
	}
	var docs []doc
	switch doctype {
	case "Exchange Rate":
		list, err := s.store.ListRates(c)
		if err != nil {
			return nil, err
		}
		for _, r := range list {
			docs = append(docs, rateDoc(r))
		}
	case "Payment Gateway":
		list, err := s.store.ListGateways(c, false)
		if err != nil {
			return nil, err
		}
		for _, g := range list {
			docs = append(docs, gatewayDoc(g))
		}
	case "BitPlus Config":
		cfg, err := s.store.GetConfig(c)
		if err != nil {
			return nil, err
		}
		docs = append(docs, configDoc(cfg))
	case "Bit Transaction":
		var list []models.BitTransaction
		var err error
		if u.IsAdmin() {
			list, err = s.store.AllTransactions(c, "")
		} else {
			list, _, err = s.store.UserTransactions(c, u.ID)
		}
		if err != nil {
			return nil, err
		}
		for _, t := range list {
			docs = append(docs, txDoc(t))
		}
	case "Bit Transaction History":
		list, err := s.store.HistoryDocs(c, owner)
		if err != nil {
			return nil, err
		}
		for _, h := range list {
			docs = append(docs, historyDoc(h))
		}
	case "Bit Notification":
		list, err := s.store.ListNotifications(c, u.ID)
		if err != nil {
			return nil, err
		}
		for _, n := range list {
			docs = append(docs, notificationDoc(n, u.Phone))
		}
	case "User Data":
		docs = append(docs, userDataDoc(u))
	default:
		return nil, store.ErrNotFound
	}
	return docs, nil
}

func (s *Server) fList(c *gin.Context) {
	docs, err := s.fDocs(c, c.Param("doctype"))
	if err != nil {
		fFail(c, err)
		return
	}
	fData(c, listParams(c, docs))
}

func (s *Server) fGet(c *gin.Context) {
	doctype, name := c.Param("doctype"), c.Param("name")
	docs, err := s.fDocs(c, doctype)
	if err != nil {
		fFail(c, err)
		return
	}
	for _, d := range docs {
		// Single / per-user doctypes have exactly one visible document.
		if d["name"] == name || doctype == "BitPlus Config" || doctype == "User Data" {
			fData(c, d)
			return
		}
	}
	fFail(c, store.ErrNotFound)
}

func (s *Server) fCreate(c *gin.Context) {
	args, u := fArgs(c), currentUser(c)
	switch c.Param("doctype") {
	case "Bit Transaction":
		amount, err := decimal.NewFromString(str(args, "amount"))
		if err != nil {
			fFail(c, store.ValidationError("Amount must be a number."))
			return
		}
		in := store.NewTransaction{
			FromExchange: str(args, "from_exchange"), ToExchange: str(args, "to_exchange"), Amount: amount,
			FromName: str(args, "from_name"), FromNumber: str(args, "from_number"), FromNetwork: str(args, "from_network"),
			ToName: str(args, "to_name"), ToNumber: str(args, "to_number"), ToNetwork: str(args, "to_network"),
		}
		if in.ToExchange == "" { // the Frappe form filled this in as "the other currency"
			in.ToExchange = map[string]string{"USD": "USDT", "USDT": "USD"}[in.FromExchange]
		}
		if gw := str(args, "payment_gateway"); gw != "" {
			id, err := strconv.ParseInt(gw, 10, 64)
			if err != nil {
				fFail(c, store.ValidationError("Payment gateway is not available."))
				return
			}
			in.PaymentGatewayID = &id
		}
		t, err := s.store.CreateTransaction(c, u, in)
		if err != nil {
			fFail(c, err)
			return
		}
		// The app may create the document already marked as paid.
		if want := str(args, "exchange_status"); want != "" && want != t.ExchangeStatus {
			if t, err = s.fChangeStatus(c, t.ID, store.StatusChange{Status: want}); err != nil {
				fFail(c, err)
				return
			}
		}
		fData(c, txDoc(t))

	case "Bit Transaction History":
		// Submitting a history entry is how Frappe changed a transaction's status.
		t, err := s.store.TransactionByCode(c, str(args, "transaction"), u)
		if err != nil {
			fFail(c, err)
			return
		}
		change := store.StatusChange{
			Status:            str(args, "status"),
			NotificationTitle: str(args, "notification_title"),
			NotificationText:  str(args, "notification_text"),
		}
		if v, ok := args["send_notification"]; ok {
			send := truthy(v)
			change.SendNotification = &send
		}
		if _, err := s.fChangeStatus(c, t.ID, change); err != nil {
			fFail(c, err)
			return
		}
		list, err := s.store.HistoryDocs(c, t.UserID)
		if err != nil {
			fFail(c, err)
			return
		}
		for _, h := range list { // newest first
			if h.TransactionID == t.ID {
				fData(c, historyDoc(h))
				return
			}
		}
		fFail(c, store.ErrNotFound)

	default:
		fError(c, http.StatusForbidden, "PermissionError", "Not permitted")
	}
}

func (s *Server) fChangeStatus(c *gin.Context, id int64, change store.StatusChange) (models.BitTransaction, error) {
	res, err := s.store.ChangeStatus(c, id, currentUser(c), change)
	if err != nil {
		return models.BitTransaction{}, err
	}
	s.afterStatusChange(res)
	return res.Transaction, nil
}

func (s *Server) fUpdate(c *gin.Context) {
	args, u, name := fArgs(c), currentUser(c), c.Param("name")
	switch c.Param("doctype") {
	case "Bit Transaction":
		t, err := s.store.TransactionByCode(c, name, u)
		if err != nil {
			fFail(c, err)
			return
		}
		if want := str(args, "exchange_status"); want != "" && want != t.ExchangeStatus {
			if t, err = s.fChangeStatus(c, t.ID, store.StatusChange{Status: want}); err != nil {
				fFail(c, err)
				return
			}
		}
		fData(c, txDoc(t))

	case "Bit Transaction History":
		// Name is "<transaction>-<000123>"; only "seen" can change after submit.
		id, err := strconv.ParseInt(name[strings.LastIndex(name, "-")+1:], 10, 64)
		if err != nil {
			fFail(c, store.ErrNotFound)
			return
		}
		owner := u.ID
		if u.IsAdmin() {
			owner = 0
		}
		if v, ok := args["seen"]; ok {
			if err := s.store.MarkHistorySeen(c, id, owner, truthy(v)); err != nil {
				fFail(c, err)
				return
			}
		}
		s.fGet(c)

	case "User Data":
		if token := strPtr(args, "fcm_token"); token != nil {
			if err := s.store.SetFCMToken(c, u.ID, *token); err != nil {
				fFail(c, err)
				return
			}
		}
		updated, err := s.store.UpdateProfile(c, u.ID, store.ProfileUpdate{
			FullName: strPtr(args, "full_name"), Email: strPtr(args, "email"), Gender: strPtr(args, "gender"),
			Bio: strPtr(args, "bio"), ProfileImage: strPtr(args, "profile_image"),
			EVCNumber: strPtr(args, "evc_number"), EdahabNumber: strPtr(args, "edahab_number"),
			USDTToken: strPtr(args, "usdt_token"), SalaamAccount: strPtr(args, "salaam_account"),
			DahabshiilAccount: strPtr(args, "dahabshiil_account"),
		})
		if err != nil {
			fFail(c, err)
			return
		}
		fData(c, userDataDoc(updated))

	default:
		fError(c, http.StatusForbidden, "PermissionError", "Not permitted")
	}
}

// ---- list parameters: filters, order_by, paging, fields ----

type filter struct {
	field, op string
	value     any
}

// parseFilters accepts both Frappe forms: {"field": value | [op, value]} and
// [[field, op, value], ...] (optionally prefixed with the doctype).
func parseFilters(raw string) []filter {
	var out []filter
	var asMap map[string]any
	var asList [][]any
	if json.Unmarshal([]byte(raw), &asMap) == nil {
		for field, v := range asMap {
			if pair, ok := v.([]any); ok && len(pair) == 2 {
				out = append(out, filter{field, strings.ToLower(fmt.Sprint(pair[0])), pair[1]})
			} else {
				out = append(out, filter{field, "=", v})
			}
		}
	} else if json.Unmarshal([]byte(raw), &asList) == nil {
		for _, f := range asList {
			if len(f) >= 4 { // [doctype, field, op, value, ...]
				f = f[1:4]
			}
			if len(f) == 3 {
				out = append(out, filter{fmt.Sprint(f[0]), strings.ToLower(fmt.Sprint(f[1])), f[2]})
			}
		}
	}
	return out
}

func (f filter) match(d doc) bool {
	have := fmt.Sprint(d[f.field])
	in := func() bool {
		list, _ := f.value.([]any)
		for _, v := range list {
			if fmt.Sprint(v) == have {
				return true
			}
		}
		return false
	}
	switch f.op {
	case "=":
		return have == fmt.Sprint(f.value)
	case "!=":
		return have != fmt.Sprint(f.value)
	case "in":
		return in()
	case "not in":
		return !in()
	case "like":
		needle := strings.ToLower(strings.Trim(fmt.Sprint(f.value), "%"))
		return strings.Contains(strings.ToLower(have), needle)
	case ">", "<", ">=", "<=":
		cmp := compare(d[f.field], f.value)
		return map[string]bool{">": cmp > 0, "<": cmp < 0, ">=": cmp >= 0, "<=": cmp <= 0}[f.op]
	}
	return false // unknown operator: match nothing rather than leak everything
}

// compare orders two values numerically when both are numbers, else as text
// (Frappe timestamps sort correctly as text).
func compare(a, b any) int {
	fa, errA := strconv.ParseFloat(fmt.Sprint(a), 64)
	fb, errB := strconv.ParseFloat(fmt.Sprint(b), 64)
	if errA == nil && errB == nil {
		switch {
		case fa < fb:
			return -1
		case fa > fb:
			return 1
		}
		return 0
	}
	return strings.Compare(fmt.Sprint(a), fmt.Sprint(b))
}

func listParams(c *gin.Context, docs []doc) []doc {
	out := make([]doc, 0, len(docs))
	filters := parseFilters(c.Query("filters"))
docs:
	for _, d := range docs {
		for _, f := range filters {
			if !f.match(d) {
				continue docs
			}
		}
		out = append(out, d)
	}

	// order_by: "creation desc", possibly written as `tabDocType`.`creation` desc
	if parts := strings.Fields(c.Query("order_by")); len(parts) > 0 {
		field := strings.Trim(parts[0][strings.LastIndex(parts[0], ".")+1:], "`")
		desc := len(parts) > 1 && strings.EqualFold(parts[1], "desc")
		sort.SliceStable(out, func(i, j int) bool {
			if desc {
				return compare(out[i][field], out[j][field]) > 0
			}
			return compare(out[i][field], out[j][field]) < 0
		})
	}

	// Paging. Frappe's default page is 20 rows; 0 means everything.
	start, _ := strconv.Atoi(c.Query("limit_start"))
	limit := 20
	for _, key := range []string{"limit_page_length", "limit"} {
		if v := c.Query(key); v != "" {
			limit, _ = strconv.Atoi(v)
			break
		}
	}
	if start > len(out) {
		start = len(out)
	}
	out = out[max(start, 0):]
	if limit > 0 && limit < len(out) {
		out = out[:limit]
	}

	// fields=["name","amount"] projects; "*" or no parameter returns whole documents.
	var fields []string
	if json.Unmarshal([]byte(c.Query("fields")), &fields) == nil && len(fields) > 0 {
		for _, f := range fields {
			if f == "*" {
				return out
			}
		}
		for i, d := range out {
			p := doc{}
			for _, f := range fields {
				p[f] = d[f]
			}
			out[i] = p
		}
	}
	return out
}
