//go:build integration

package app_test

import (
	"net/http"
	"net/url"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestOrderSearch finds a customer's orders by product, shop, order number and
// status, and never another customer's. A shop finds its own orders the same
// way, by the customer's name instead of the shop's.
func TestOrderSearch(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Reading Lamp", 100))
	rice := createProduct(t, server, seller.Token, validProduct("ข้าวหอมมะลิ", 200))
	deliverProduct(t, server, seller, customer, lamp, "find-lamp")
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token, "rice-order-to-find", map[string]any{
		"product_id": rice.ID.Hex(), "quantity": 1,
	}), http.StatusOK)

	list := func(path, token, search, status string) []model.Order {
		t.Helper()
		query := url.Values{"search": {search}, "status": {status}}
		response := server.request(t, http.MethodGet, path+"?"+query.Encode(), token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var orders []model.Order
		decodeJSON(t, response.Data, &orders)
		return orders
	}
	find := func(token, search, status string) []model.Order {
		t.Helper()
		return list("/api/v1/orders", token, search, status)
	}
	all := find(customer.Token, "", "")
	if len(all) != 2 {
		t.Fatalf("orders = %d", len(all))
	}
	riceID := all[0].ID.Hex()
	tests := []struct {
		name, search, status, product string
	}{
		{"part of a name in another case", "LAMP", "", "Reading Lamp"},
		{"part of a Thai name", "หอม", "", "ข้าวหอมมะลิ"},
		{"the number the app shows", "#" + strings.ToUpper(riceID[len(riceID)-8:]), "", "ข้าวหอมมะลิ"},
		{"a status", "", "delivered", "Reading Lamp"},
		{"one of two statuses", "", "pending_payment,paid", "ข้าวหอมมะลิ"},
		{"a name and a status that differ", "lamp", "pending_payment", ""},
		{"text that looks like a pattern", ".*", "", ""},
		{"the start of an order number", riceID[:8] + "x", "", ""},
	}
	for side, token := range map[string]string{"/api/v1/orders": customer.Token, "/api/v1/seller/orders": seller.Token} {
		for _, test := range tests {
			found := list(side, token, test.search, test.status)
			if test.product == "" {
				if len(found) != 0 {
					t.Errorf("%s %s: %d orders", side, test.name, len(found))
				}
				continue
			}
			if len(found) != 1 || found[0].Items[0].Name != test.product {
				t.Errorf("%s %s: %+v", side, test.name, found)
			}
		}
	}
	name := all[0].CustomerName
	if buyer := list("/api/v1/seller/orders", seller.Token, name, ""); len(buyer) != 2 {
		t.Errorf("the shop's orders by customer %q: %d orders", name, len(buyer))
	}
	if shop := find(customer.Token, all[0].SellerName, ""); len(shop) != 2 {
		t.Errorf("by shop %q: %d orders", all[0].SellerName, len(shop))
	}
	if other := find(seller.Token, "lamp", ""); len(other) != 0 {
		t.Errorf("another account found %d orders", len(other))
	}
	for _, bad := range []string{"status=lost", "search=" + strings.Repeat("a", 101)} {
		requireError(t, server.request(t, http.MethodGet, "/api/v1/orders?"+bad, customer.Token, "", nil),
			http.StatusBadRequest, "validation_error")
		requireError(t, server.request(t, http.MethodGet, "/api/v1/seller/orders?"+bad, seller.Token, "", nil),
			http.StatusBadRequest, "validation_error")
	}
}
