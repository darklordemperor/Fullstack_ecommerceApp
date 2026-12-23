//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestBuyAgainRefillsTheCartAtTodaysPrice(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Again Lamp", 150))
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": lamp.ID.Hex(), "quantity": 2,
	}), http.StatusOK)
	placed := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "integration-buy-again-0001", map[string]any{})
	requireSuccess(t, placed, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, placed.Data, &checkout)
	path := "/api/v1/orders/" + checkout.OrderIDs[0] + "/buy-again"

	raised := validProduct("Again Lamp", 175)
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+lamp.ID.Hex(), seller.Token, "", raised), http.StatusOK)
	again := server.request(t, http.MethodPost, path, customer.Token, "", nil)
	requireSuccess(t, again, http.StatusOK)
	var result model.BuyAgainResult
	decodeJSON(t, again.Data, &result)
	if result.Added != 2 || len(result.Cart.Items) != 1 || result.Cart.Items[0].PriceSatang != 17500 {
		t.Fatalf("buy again = %+v, cart %+v", result, result.Cart)
	}

	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/products/"+lamp.ID.Hex(), seller.Token, "", nil), http.StatusOK)
	gone := server.request(t, http.MethodPost, path, customer.Token, "", nil)
	requireSuccess(t, gone, http.StatusOK)
	decodeJSON(t, gone.Data, &result)
	if result.Added != 0 || result.Lines[0].Reason != model.BuyAgainUnavailable {
		t.Fatalf("a deleted product = %+v", result.Lines)
	}
	requireError(t, server.request(t, http.MethodPost, path, seller.Token, "", nil), http.StatusNotFound, "not_found")
}
