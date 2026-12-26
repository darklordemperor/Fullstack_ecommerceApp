//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestTabBadgesCountProductsAndUnreadNotifications(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	badges := func() model.TabBadges {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/users/me/badges", customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var result model.TabBadges
		decodeJSON(t, response.Data, &result)
		return result
	}
	if got := badges(); got != (model.TabBadges{}) {
		t.Fatalf("a new customer has %+v, want nothing", got)
	}

	createPaidOrder(t, server, seller, customer, "Bought lamp")
	draft := validProduct("Lamp in two sizes", 100)
	draft["variants"] = []map[string]any{
		{"sku": "S", "name": "Small", "options": map[string]string{"size": "S"}, "price": 100, "stock": 5},
		{"sku": "L", "name": "Large", "options": map[string]string{"size": "L"}, "price": 100, "stock": 5},
	}
	lamp := createProduct(t, server, seller.Token, draft)
	for _, variant := range lamp.Variants {
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
			"product_id": lamp.ID.Hex(), "variant_id": variant.ID, "quantity": 2,
		}), http.StatusOK)
	}
	got := badges()
	if got.CartProducts != 1 || got.UnreadNotifications < 1 {
		t.Fatalf("badges are %+v, want one product and the order's notification", got)
	}

	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/notifications/read-all", customer.Token, "", nil), http.StatusOK)
	if got := badges(); got.UnreadNotifications != 0 {
		t.Fatalf("%d notifications stay unread after reading all", got.UnreadNotifications)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/users/me/badges", "", "", nil), http.StatusUnauthorized, "unauthorized")
}
