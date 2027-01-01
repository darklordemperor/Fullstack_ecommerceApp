//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestStockForecastEndpoint counts paid units only, for the shop's own
// products.
func TestStockForecastEndpoint(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Forecast lamp", 100))
	unpaid := createProduct(t, server, seller.Token, validProduct("Forecast vase", 100))
	createProduct(t, server, seller.Token, validProduct("Never sold", 100))
	deliverProduct(t, server, seller, customer, lamp, "forecast-lamp")
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token, "forecast-unpaid-order", map[string]any{
		"product_id": unpaid.ID.Hex(), "quantity": 1,
	}), http.StatusOK)

	response := server.request(t, http.MethodGet, "/api/v1/seller/stock-forecast", seller.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var rows []model.StockForecast
	decodeJSON(t, response.Data, &rows)
	// Ten units, one sold on the product's first day.
	if len(rows) != 1 || rows[0].ProductID != lamp.ID || rows[0].Stock != 9 ||
		rows[0].UnitsSold != 1 || rows[0].SoldInDays != 1 || rows[0].DaysLeft != 9 {
		t.Fatalf("forecast = %+v", rows)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/seller/stock-forecast", customer.Token, "", nil),
		http.StatusForbidden, "forbidden")
}
