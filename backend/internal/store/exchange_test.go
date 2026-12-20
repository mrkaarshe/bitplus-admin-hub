package store

import (
	"testing"

	"github.com/shopspring/decimal"
)

func TestFees(t *testing.T) {
	d := decimal.RequireFromString
	cases := []struct{ amount, rate, broker, fee, brokerFee, balance string }{
		{"100", "2", "10", "2", "0.2", "98"},
		{"33.33", "2.5", "50", "0.83", "0.42", "32.5"}, // rounds half up to cents
		{"50", "0", "10", "0", "0", "50"},
	}
	for _, c := range cases {
		fee, brokerFee, balance := Fees(d(c.amount), d(c.rate), d(c.broker))
		if !fee.Equal(d(c.fee)) || !brokerFee.Equal(d(c.brokerFee)) || !balance.Equal(d(c.balance)) {
			t.Errorf("Fees(%s, %s%%, %s%%) = %s, %s, %s; want %s, %s, %s",
				c.amount, c.rate, c.broker, fee, brokerFee, balance, c.fee, c.brokerFee, c.balance)
		}
	}
}
