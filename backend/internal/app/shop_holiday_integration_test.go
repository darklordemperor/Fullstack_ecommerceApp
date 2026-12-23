//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestShopOnHolidayTakesNoOrdersUntilItIsBack(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Holiday Lamp", 150))
	today := model.BangkokDay(time.Now())
	until := model.BangkokDay(time.Now().AddDate(0, 0, 7))

	requireError(t, server.request(t, http.MethodPut, "/api/v1/seller/holiday", seller.Token, "", map[string]any{"until": today}),
		http.StatusBadRequest, "invalid_shop_holiday")
	requireError(t, server.request(t, http.MethodPut, "/api/v1/seller/holiday", customer.Token, "", map[string]any{"until": until}),
		http.StatusForbidden, "forbidden")
	closed := server.request(t, http.MethodPut, "/api/v1/seller/holiday", seller.Token, "", map[string]any{"until": until, "message": " Back soon "})
	requireSuccess(t, closed, http.StatusOK)
	var profile model.SellerProfile
	decodeJSON(t, closed.Data, &profile)
	if profile.HolidayUntil != until || profile.HolidayMessage != "Back soon" {
		t.Fatalf("holiday not stored: %+v", profile)
	}
	// Saving the shop's other details keeps the holiday.
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/profile", seller.Token, "", map[string]any{"description": "Lamps"}), http.StatusOK)

	lines := map[string]any{"lines": []map[string]any{{"product_id": lamp.ID.Hex(), "quantity": 1}}}
	quoted := server.request(t, http.MethodPost, "/api/v1/cart/shipping-quote", customer.Token, "", lines)
	requireSuccess(t, quoted, http.StatusOK)
	var quote model.ShippingQuote
	decodeJSON(t, quoted.Data, &quote)
	if quote.Sellers[0].HolidayUntil != until {
		t.Fatalf("quote = %+v, want the return date %s", quote, until)
	}
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": lamp.ID.Hex(), "quantity": 1,
	}), http.StatusOK)
	checkout := func(key string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, key, map[string]any{})
	}
	requireError(t, checkout("integration-holiday-0001"), http.StatusConflict, "shop_on_holiday")

	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/seller/holiday", seller.Token, "", nil), http.StatusOK)
	// The refused checkout left nothing behind: the same key now works.
	requireSuccess(t, checkout("integration-holiday-0001"), http.StatusOK)
}
