//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestCopyProduct copies what describes a product and nothing that happened to
// it, and tells followers once the copy is shown.
func TestCopyProduct(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastRestockSweeps)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	requireSuccess(t, server.request(t, http.MethodPut,
		"/api/v1/sellers/"+seller.User.ID.Hex()+"/follow", customer.Token, "", nil), http.StatusOK)

	draft := validProduct("Canvas Bag", 250)
	draft["variants"] = []map[string]any{
		{"sku": "BAG-S", "name": "Small", "price": 250, "stock": 4, "options": map[string]string{"Size": "S"}},
		{"sku": "BAG-L", "name": "Large", "price": 300, "stock": 6, "options": map[string]string{"Size": "L"}},
	}
	original := createProduct(t, server, seller.Token, draft)
	path := "/api/v1/seller/products/" + original.ID.Hex()
	requireSuccess(t, server.request(t, http.MethodPut, path+"/quantity-discount", seller.Token, "",
		map[string]any{"min_quantity": 3, "discount_percent": 10}), http.StatusOK)

	copied := func(body any) model.Product {
		t.Helper()
		response := server.request(t, http.MethodPost, path+"/copy", seller.Token, "", body)
		requireSuccess(t, response, http.StatusCreated)
		var product model.Product
		decodeJSON(t, response.Data, &product)
		return product
	}
	if named := copied(nil); named.Name != "Canvas Bag (copy)" {
		t.Fatalf("name = %q", named.Name)
	}
	bag := copied(map[string]any{"name": " Travel Bag "})
	if bag.Name != "Travel Bag" || bag.ID == original.ID || !bag.Hidden || bag.Stock != 0 ||
		bag.PriceSatang != original.PriceSatang || bag.Category != original.Category ||
		bag.QuantityDiscount == nil || len(bag.Variants) != 2 {
		t.Fatalf("copy = %+v", bag)
	}
	for i, variant := range bag.Variants {
		before := original.Variants[i]
		if variant.ID == before.ID || variant.Stock != 0 || variant.SKU != before.SKU ||
			variant.Options["Size"] != before.Options["Size"] {
			t.Fatalf("variant = %+v, original %+v", variant, before)
		}
	}

	// The original is as it was, and shoppers do not see the copy.
	response := server.request(t, http.MethodGet, path, seller.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var after model.Product
	decodeJSON(t, response.Data, &after)
	if after.Stock != 10 || after.Hidden {
		t.Fatalf("original = %+v", after)
	}
	bagPath := "/api/v1/products/" + bag.ID.Hex()
	requireError(t, server.request(t, http.MethodGet, bagPath, "", "", nil), http.StatusNotFound, "not_found")
	requireError(t, server.request(t, http.MethodPost, path+"/copy", customer.Token, "", nil),
		http.StatusForbidden, "forbidden")
	requireError(t, server.request(t, http.MethodPost,
		"/api/v1/seller/products/"+model.NewID().Hex()+"/copy", seller.Token, "", nil),
		http.StatusNotFound, "not_found")

	// Shown, hidden and shown again is one piece of news.
	stop := runWorkers(t, server)
	defer stop()
	hidden := "/api/v1/seller/products/" + bag.ID.Hex() + "/hidden"
	for _, method := range []string{http.MethodDelete, http.MethodPut, http.MethodDelete} {
		requireSuccess(t, server.request(t, method, hidden, seller.Token, "", nil), http.StatusOK)
		// News about a product that is hidden again would not go out.
		waitForOutboxDrained(t, server)
	}
	requireSuccess(t, server.request(t, http.MethodGet, bagPath, "", "", nil), http.StatusOK)
	news := func() int {
		count := 0
		for _, notice := range notificationsOf(t, server, customer.Token) {
			if notice.Data["product_id"] == bag.ID.Hex() {
				count++
			}
		}
		return count
	}
	if got := news(); got != 1 {
		t.Fatalf("%d notifications about the copy", got)
	}
}
