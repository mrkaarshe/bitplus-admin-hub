package store

import (
	"slices"
	"testing"

	"bitplus/internal/models"
)

// A customer reports a payment; only staff may confirm that money arrived.
func TestCustomerCannotVerifyOwnPayment(t *testing.T) {
	customer := models.User{ID: 1, Role: models.RoleCustomer}
	admin := models.User{ID: 2, Role: models.RoleAdmin}
	tx := models.BitTransaction{ExchangeStatus: models.StatusPaymentVerification}
	if got := AllowedTransitions(tx, customer); len(got) != 0 {
		t.Errorf("customer may move a payment under verification to %v", got)
	}
	if !slices.Contains(AllowedTransitions(tx, admin), models.StatusProcessing) {
		t.Error("admin cannot verify a payment")
	}
}

func TestPaidFrom(t *testing.T) {
	tx := models.BitTransaction{FromNumber: "252610000001"}
	cases := []struct{ status, number, want string }{
		{models.StatusPaymentVerification, " 252610000002 ", "252610000002"},
		{models.StatusPaymentVerification, "", "252610000001"},
		{models.StatusProcessing, "252610000002", "252610000001"},
	}
	for _, c := range cases {
		if got := paidFrom(tx, StatusChange{Status: c.status, FromNumber: c.number}); got != c.want {
			t.Errorf("%s with %q: got %q, want %q", c.status, c.number, got, c.want)
		}
	}
}
