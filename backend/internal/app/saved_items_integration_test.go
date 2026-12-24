//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestSaveForLater(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Later Lamp", 150))
	line := map[string]any{"product_id": lamp.ID.Hex()}
	readCart := func(method, path string, body any) model.Cart {
		t.Helper()
		response := server.request(t, method, path, customer.Token, "", body)
		requireSuccess(t, response, http.StatusOK)
		var cart model.Cart
		decodeJSON(t, response.Data, &cart)
		return cart
	}
	if cart := readCart(http.MethodPost, "/api/v1/cart/add", map[string]any{"product_id": lamp.ID.Hex(), "quantity": 2}); cart.SavedItems == nil {
		t.Error("a new cart must answer an empty saved list, not null")
	}
	if cart := readCart(http.MethodPost, "/api/v1/cart/save-for-later", line); len(cart.Items) != 0 || len(cart.SavedItems) != 1 {
		t.Fatalf("after saving = %+v", cart)
	}
	requireError(t, server.request(t, http.MethodPost, "/api/v1/cart/save-for-later", customer.Token, "", line), http.StatusNotFound, "not_found")
	requireError(t, server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "integration-save-later-0001", map[string]any{}), http.StatusBadRequest, "bad_request")

	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+lamp.ID.Hex(), seller.Token, "", validProduct("Later Lamp", 175)), http.StatusOK)
	saved := readCart(http.MethodGet, "/api/v1/cart", nil).SavedItems
	if len(saved) != 1 || saved[0].PriceSatang != 17500 || saved[0].Quantity != 2 || saved[0].Stock <= 0 {
		t.Fatalf("saved line = %+v, want today's price and stock", saved)
	}

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
	requireSuccess(t, export, http.StatusOK)
	var data model.PersonalDataExport
	decodeJSON(t, export.Data, &data)
	if len(data.SavedItems) != 1 || data.CartItems == nil {
		t.Errorf("export: saved %+v, cart %+v", data.SavedItems, data.CartItems)
	}

	if cart := readCart(http.MethodPost, "/api/v1/cart/move-to-cart", line); len(cart.SavedItems) != 0 || len(cart.Items) != 1 || cart.Items[0].Quantity != 2 {
		t.Fatalf("after moving back = %+v", cart)
	}
	readCart(http.MethodPost, "/api/v1/cart/save-for-later", line)
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/products/"+lamp.ID.Hex(), seller.Token, "", nil), http.StatusOK)
	if saved := readCart(http.MethodGet, "/api/v1/cart", nil).SavedItems; len(saved) != 1 || saved[0].Stock != 0 {
		t.Fatalf("a deleted product = %+v", saved)
	}
	requireError(t, server.request(t, http.MethodPost, "/api/v1/cart/move-to-cart", customer.Token, "", line), http.StatusNotFound, "not_found")
	if cart := readCart(http.MethodDelete, "/api/v1/cart/saved/"+lamp.ID.Hex(), nil); len(cart.SavedItems) != 0 {
		t.Fatalf("after removing = %+v", cart)
	}
}
