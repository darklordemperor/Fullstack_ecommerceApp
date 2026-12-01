//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestShopShippingFeeIsQuotedChargedAndPaid(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Shipping Lamp", 150))

	requireError(t,
		server.request(t, http.MethodPut, "/api/v1/seller/profile", seller.Token, "", map[string]any{
			"shipping_fee_satang": model.MaxShippingFeeSatang + 1,
		}),
		http.StatusBadRequest, "bad_request")
	updated := server.request(t, http.MethodPut, "/api/v1/seller/profile", seller.Token, "", map[string]any{
		"description": "Lamps", "shipping_fee_satang": 4000, "free_shipping_min_satang": 50000,
	})
	requireSuccess(t, updated, http.StatusOK)
	var profile model.SellerProfile
	decodeJSON(t, updated.Data, &profile)
	if profile.ShippingFeeSatang != 4000 || profile.FreeShippingMinSatang != 50000 {
		t.Fatalf("shipping rate not stored: %+v", profile)
	}

	quoteResponse := server.request(t, http.MethodPost, "/api/v1/cart/shipping-quote", customer.Token, "", map[string]any{
		"lines": []map[string]any{{"product_id": product.ID.Hex(), "quantity": 2}},
	})
	requireSuccess(t, quoteResponse, http.StatusOK)
	var quote model.ShippingQuote
	decodeJSON(t, quoteResponse.Data, &quote)
	if quote.ShippingSatang != 4000 || len(quote.Sellers) != 1 || quote.Sellers[0].SubtotalSatang != 30000 {
		t.Fatalf("unexpected shipping quote: %+v", quote)
	}

	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 2,
	}), http.StatusOK)
	checkoutResponse := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"integration-shipping-checkout-0001", map[string]any{})
	requireSuccess(t, checkoutResponse, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, checkoutResponse.Data, &checkout)

	orderResponse := server.request(t, http.MethodGet, "/api/v1/orders/"+checkout.OrderIDs[0], customer.Token, "", nil)
	requireSuccess(t, orderResponse, http.StatusOK)
	var order model.Order
	decodeJSON(t, orderResponse.Data, &order)
	if order.ShippingCostSatang != 4000 || order.SubtotalSatang != 30000 || order.TotalSatang != 34000 {
		t.Fatalf("order should carry the shop's fee: shipping=%d subtotal=%d total=%d",
			order.ShippingCostSatang, order.SubtotalSatang, order.TotalSatang)
	}
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
		"reference": checkout.Payment.Reference,
	}), http.StatusOK)

	// Over the threshold the same shop ships free.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 4,
	}), http.StatusOK)
	freeResponse := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"integration-shipping-checkout-0002", map[string]any{})
	requireSuccess(t, freeResponse, http.StatusOK)
	decodeJSON(t, freeResponse.Data, &checkout)
	orderResponse = server.request(t, http.MethodGet, "/api/v1/orders/"+checkout.OrderIDs[0], customer.Token, "", nil)
	requireSuccess(t, orderResponse, http.StatusOK)
	decodeJSON(t, orderResponse.Data, &order)
	if order.ShippingCostSatang != 0 || order.TotalSatang != 60000 {
		t.Fatalf("orders over the threshold ship free: shipping=%d total=%d", order.ShippingCostSatang, order.TotalSatang)
	}
}
