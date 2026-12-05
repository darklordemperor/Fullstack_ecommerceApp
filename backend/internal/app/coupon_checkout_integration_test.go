//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

// Reserving a coupon at checkout counts it against the customer's limit.
// MongoDB refuses $expr in an upsert's filter, so the counter must be
// created and limited in separate steps.
func TestCheckoutReservesShopCouponWithinPerUserLimit(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Coupon Lamp", 500))
	now := time.Now().UTC()
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/seller/coupons", seller.Token, "", map[string]any{
		"code": "LAMP10", "description": "10% off lamps", "discount_type": "percent", "discount_value": 10,
		"status": "active", "visibility": "public", "per_user_limit": 1,
		"starts_at": now.Add(-time.Hour), "ends_at": now.Add(24 * time.Hour),
	}), http.StatusCreated)

	checkoutWithCoupon := func(key string) apiResponse {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
			"product_id": product.ID.Hex(), "quantity": 1,
		}), http.StatusOK)
		return server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, key,
			map[string]any{"seller_coupon_code": "LAMP10"})
	}

	first := checkoutWithCoupon("coupon-limit-checkout-0001")
	requireSuccess(t, first, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, first.Data, &checkout)
	ordersResponse := server.request(t, http.MethodGet, "/api/v1/orders", customer.Token, "", nil)
	requireSuccess(t, ordersResponse, http.StatusOK)
	var orders []model.Order
	decodeJSON(t, ordersResponse.Data, &orders)
	if len(orders) != 1 || orders[0].ID.Hex() != checkout.OrderIDs[0] ||
		len(orders[0].CouponApplications) != 1 || orders[0].CouponApplications[0].Code != "LAMP10" ||
		orders[0].TotalSatang != 45_000 {
		t.Fatalf("order after coupon checkout: %+v", orders)
	}

	requireError(t, checkoutWithCoupon("coupon-limit-checkout-0002"), http.StatusConflict, "conflict")
}
