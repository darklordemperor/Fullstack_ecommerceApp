//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestDeliveryDatesArePromisedAtCheckout(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Dated lamp", 150))
	inDays := func(days int) string { return model.BangkokDay(time.Now().AddDate(0, 0, days)) }
	save := func(body map[string]any) model.SellerProfileView {
		t.Helper()
		response := server.request(t, http.MethodPut, "/api/v1/seller/profile", seller.Token, "", body)
		requireSuccess(t, response, http.StatusOK)
		var profile model.SellerProfileView
		decodeJSON(t, response.Data, &profile)
		return profile
	}

	requireError(t, server.request(t, http.MethodPut, "/api/v1/seller/profile", seller.Token, "",
		map[string]any{"packing_days": 1, "delivery_min_days": 4, "delivery_max_days": 2}),
		http.StatusBadRequest, "bad_request")
	save(map[string]any{"packing_days": 1, "delivery_min_days": 1, "delivery_max_days": 3})
	// An older app knows nothing of the times and must not take them back.
	profile := save(map[string]any{"description": "Lamps"})
	if profile.PackingDays != 1 || profile.DeliveryMaxDays != 3 ||
		profile.EstimatedDeliveryFrom != inDays(2) || profile.EstimatedDeliveryUntil != inDays(4) {
		t.Fatalf("profile = %+v", profile)
	}

	orderID := deliverProduct(t, server, seller, customer, lamp, "dated-lamp")
	save(map[string]any{"packing_days": 20, "delivery_min_days": 20, "delivery_max_days": 30})
	response := server.request(t, http.MethodGet, "/api/v1/orders/"+orderID.Hex(), customer.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var order model.Order
	decodeJSON(t, response.Data, &order)
	if order.EstimatedDeliveryFrom != inDays(2) || order.EstimatedDeliveryUntil != inDays(4) {
		t.Fatalf("the order promises %s to %s", order.EstimatedDeliveryFrom, order.EstimatedDeliveryUntil)
	}

	cleared := save(map[string]any{"packing_days": 0, "delivery_min_days": 0, "delivery_max_days": 0})
	if cleared.EstimatedDeliveryFrom != "" {
		t.Fatalf("no times, but a date: %+v", cleared)
	}
}
