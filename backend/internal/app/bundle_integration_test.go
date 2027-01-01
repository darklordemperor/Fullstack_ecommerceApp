//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestBundlesPriceEveryStepAlike(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Bundle lamp", 100))
	bulb := createProduct(t, server, seller.Token, validProduct("Bundle bulb", 50))
	const path = "/api/v1/seller/bundles"
	bundle := func(name string, percent int, products ...string) map[string]any {
		return map[string]any{"name": name, "product_ids": products, "discount_percent": percent}
	}
	lampID, bulbID := lamp.ID.Hex(), bulb.ID.Hex()
	for _, body := range []map[string]any{
		bundle("", 10, lampID, bulbID), bundle("One", 10, lampID, lampID), bundle("Free", 91, lampID, bulbID),
		bundle("Foreign", 10, lampID, model.NewID().Hex()),
	} {
		requireError(t, server.request(t, http.MethodPost, path, seller.Token, "", body), http.StatusBadRequest, "invalid_bundle")
	}
	requireError(t, server.request(t, http.MethodPost, path, customer.Token, "", bundle("Set", 10, lampID, bulbID)),
		http.StatusForbidden, "forbidden")
	response := server.request(t, http.MethodPost, path, seller.Token, "", bundle("Light set", 10, lampID, bulbID))
	requireSuccess(t, response, http.StatusCreated)
	var created model.SellerBundle
	decodeJSON(t, response.Data, &created)
	if len(created.Products) != 2 || created.Name != "Light set" {
		t.Fatalf("created = %+v", created)
	}

	offers := func() []model.BundleOffer {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/products/"+bulbID+"/bundles", "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var list []model.BundleOffer
		decodeJSON(t, response.Data, &list)
		return list
	}
	if list := offers(); len(list) != 1 || list[0].RegularSatang != 15_000 || list[0].PriceSatang != 13_500 {
		t.Fatalf("offers = %+v", list)
	}

	// Two lamps and a bulb: one set, 10.00 off a lamp and 5.00 off the bulb.
	lines := []map[string]any{
		{"product_id": lampID, "quantity": 2}, {"product_id": bulbID, "quantity": 1},
	}
	for _, line := range lines {
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", line), http.StatusOK)
	}
	response = server.request(t, http.MethodPost, "/api/v1/cart/shipping-quote", customer.Token, "", map[string]any{"lines": lines})
	requireSuccess(t, response, http.StatusOK)
	var shipping model.ShippingQuote
	decodeJSON(t, response.Data, &shipping)
	if shipping.BundleDiscountSatang != 1_500 || shipping.Sellers[0].SubtotalSatang != 23_500 {
		t.Fatalf("shipping quote = %+v", shipping)
	}
	response = server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "integration-bundle-checkout", map[string]any{})
	requireSuccess(t, response, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, response.Data, &checkout)
	orderPath := "/api/v1/orders/" + checkout.OrderIDs[0]
	response = server.request(t, http.MethodGet, orderPath, customer.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var order model.Order
	decodeJSON(t, response.Data, &order)
	if order.SubtotalSatang != 23_500 || order.TotalSatang != 23_500 || order.DiscountSatang != 0 {
		t.Fatalf("order = %+v", order)
	}
	for _, item := range order.Items {
		want := map[model.ID]int64{lamp.ID: 1_000, bulb.ID: 500}[item.ProductID]
		if item.BundleDiscountSatang != want {
			t.Fatalf("line %s = %d, want %d", item.Name, item.BundleDiscountSatang, want)
		}
	}
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
		map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
	if status, _, _ := rawGet(t, server, orderPath+"/receipt", customer.Token); status != http.StatusOK {
		t.Fatalf("receipt = %d", status)
	}

	// The reports count what was paid.
	admin := login(t, server, testAdminEmail, testPassword)
	response = server.request(t, http.MethodGet, "/api/v1/admin/sales", admin.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var report model.AdminSalesReport
	decodeJSON(t, response.Data, &report)
	var sales int64
	for _, product := range report.TopProducts {
		sales += product.SalesSatang
	}
	if sales != 23_500 {
		t.Fatalf("product sales = %d in %+v", sales, report.TopProducts)
	}

	// A returned lamp takes half of its line's discount back.
	for _, body := range []map[string]any{
		{"status": model.OrderStatusProcessing},
		{"status": model.OrderStatusShipped, "tracking_carrier": "Kerry", "tracking_number": "KER-BUNDLE"},
		{"status": model.OrderStatusDelivered},
	} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+order.ID.Hex()+"/fulfillment",
			seller.Token, "", body), http.StatusOK)
	}
	response = server.request(t, http.MethodPost, orderPath+"/returns", customer.Token, "", map[string]any{
		"kind": "refund", "reason": "damaged", "items": []any{map[string]any{"product_id": lampID, "quantity": 1}},
	})
	requireSuccess(t, response, http.StatusCreated)
	var request model.ReturnRequest
	decodeJSON(t, response.Data, &request)
	if request.RefundSatang != 9_500 || request.Items[0].BundleDiscountSatang != 500 {
		t.Fatalf("return = %+v", request)
	}

	// A flash sale of one product ends the offer, and the discount with it.
	now := time.Now().UTC()
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/seller/flash-sales", seller.Token, "", map[string]any{
		"product_id": bulbID, "discount_percent": 20, "quantity_limit": 10, "per_customer_limit": 5,
		"starts_at": now, "ends_at": now.Add(2 * time.Hour),
	}), http.StatusCreated)
	response = server.request(t, http.MethodPost, "/api/v1/cart/shipping-quote", customer.Token, "", map[string]any{"lines": lines})
	requireSuccess(t, response, http.StatusOK)
	decodeJSON(t, response.Data, &shipping)
	if shipping.BundleDiscountSatang != 0 {
		t.Fatalf("with a flash sale = %+v", shipping)
	}

	requireError(t, server.request(t, http.MethodDelete, path+"/"+model.NewID().Hex(), seller.Token, "", nil),
		http.StatusNotFound, "not_found")
	requireSuccess(t, server.request(t, http.MethodDelete, path+"/"+created.ID.Hex(), seller.Token, "", nil), http.StatusOK)
	response = server.request(t, http.MethodGet, path, seller.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var left []model.SellerBundle
	decodeJSON(t, response.Data, &left)
	if len(left) != 0 {
		t.Fatalf("left = %+v", left)
	}
}
