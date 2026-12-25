//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestHiddenProductLeavesTheShopButKeepsItsHistory hides a product that is in
// a cart, a wishlist and an unpaid order.
func TestHiddenProductLeavesTheShopButKeepsItsHistory(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastRestockSweeps)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Hideaway Lamp", 150))
	createProduct(t, server, seller.Token, validProduct("Visible Lamp", 150))
	api, id := "/api/v1", lamp.ID.Hex()
	get := func(path, token string, target any) {
		t.Helper()
		response := server.request(t, http.MethodGet, api+path, token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		decodeJSON(t, response.Data, target)
	}
	listed := func(path string) int64 {
		t.Helper()
		var page model.ProductPage
		get(path, "", &page)
		if int64(len(page.Items)) != page.Meta.Total {
			t.Fatalf("%s: %d items, total %d", path, len(page.Items), page.Meta.Total)
		}
		return page.Meta.Total
	}
	line := map[string]any{"product_id": id, "quantity": 1}
	requireSuccess(t, server.request(t, http.MethodPost, api+"/cart/add", customer.Token, "", line), http.StatusOK)
	requireSuccess(t, server.request(t, http.MethodPut, api+"/wishlist/"+id, customer.Token, "", nil), http.StatusOK)
	bought := server.request(t, http.MethodPost, api+"/cart/buy-now", customer.Token, "hidden-lamp-bought-before", line)
	requireSuccess(t, bought, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, bought.Data, &checkout)

	hide := api + "/seller/products/" + id + "/hidden"
	requireError(t, server.request(t, http.MethodPut, hide, customer.Token, "", nil), http.StatusForbidden, "forbidden")
	requireSuccess(t, server.request(t, http.MethodPut, hide, seller.Token, "", nil), http.StatusOK)

	for _, path := range []string{"/products", "/products?search=Lamp&sort=relevance", "/products?search=lamp", "/products?category=" + lamp.Category} {
		if got := listed(path); got != 1 {
			t.Fatalf("%s lists %d products, want only the visible one", path, got)
		}
	}
	var suggestions model.SearchSuggestions
	get("/products/suggestions?q=Hideaway", "", &suggestions)
	if len(suggestions.Products) != 0 {
		t.Fatalf("suggestions = %+v", suggestions.Products)
	}
	var wishlist []model.Product
	get("/wishlist", customer.Token, &wishlist)
	if len(wishlist) != 0 {
		t.Fatalf("wishlist = %+v", wishlist)
	}
	if status := server.request(t, http.MethodGet, api+"/products/"+id, "", "", nil).status; status != http.StatusNotFound {
		t.Fatalf("hidden product page: %d", status)
	}
	if status := server.request(t, http.MethodPost, api+"/cart/buy-now", customer.Token, "hidden-lamp-bought-after", line).status; status != http.StatusNotFound {
		t.Fatalf("buying a hidden product: %d", status)
	}
	if status := server.request(t, http.MethodPost, api+"/cart/checkout", customer.Token, "hidden-lamp-from-the-cart", nil).status; status < 400 {
		t.Fatalf("checking out a cart with a hidden product: %d", status)
	}
	var cart model.Cart
	get("/cart", customer.Token, &cart)
	if len(cart.Items) != 1 {
		t.Fatalf("cart = %+v", cart.Items)
	}
	// The order placed before can still be paid.
	requireSuccess(t, server.request(t, http.MethodPost, api+"/payments/mock/confirm", customer.Token, "",
		map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)

	// The seller still sees and edits it; editing does not show it again.
	var own model.Product
	get("/seller/products/"+id, seller.Token, &own)
	if !own.Hidden {
		t.Fatal("the seller does not see that it is hidden")
	}
	response := server.request(t, http.MethodPut, api+"/products/"+id, seller.Token, "", validProduct("Hideaway Lamp II", 120))
	requireSuccess(t, response, http.StatusOK)
	decodeJSON(t, response.Data, &own)
	if own.Name != "Hideaway Lamp II" || !own.Hidden {
		t.Fatalf("edited product = %+v", own)
	}

	requireSuccess(t, server.request(t, http.MethodDelete, hide, seller.Token, "", nil), http.StatusOK)
	if got := listed("/products"); got != 2 {
		t.Fatalf("%d products after showing it again", got)
	}
	get("/wishlist", customer.Token, &wishlist)
	if len(wishlist) != 1 || wishlist[0].Hidden {
		t.Fatalf("wishlist = %+v", wishlist)
	}
}
