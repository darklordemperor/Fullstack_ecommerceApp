package model

import (
	"encoding/json"
	"strings"
	"testing"
)

// Each list shows personal data only to those who need it.
func TestOrderCardsShowEachReaderOnlyTheirPart(t *testing.T) {
	orders := []Order{{
		CustomerName: "Somchai", CustomerNote: "Ring twice", DeliveryAddress: "1 Main Road",
		ShippingAddress: &ShippingAddress{RecipientName: "Malee", Phone: "0812345678", Line1: "1 Main Road"},
	}}
	personal := []string{"Somchai", "Ring twice", "1 Main Road", "Malee", "0812345678"}
	for name, test := range map[string]struct {
		cards []OrderCard
		shown int
	}{
		"customer": {OrderCards(orders), 0},
		"admin":    {AdminOrderCards(orders), 1},
		"shop":     {ShopOrderCards(orders), 5},
	} {
		text, err := json.Marshal(test.cards)
		if err != nil {
			t.Fatal(err)
		}
		for i, value := range personal {
			if got, want := strings.Contains(string(text), value), i < test.shown; got != want {
				t.Errorf("%s card shows %q: %t, want %t", name, value, got, want)
			}
		}
	}
}
