//go:build integration

package app_test

import (
	"net/http"
	"slices"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestRecommendations buys two products together as two customers and finds
// them suggested, while one customer's basket alone is never shown.
func TestRecommendations(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	product := func(name, category string, price float64, stock int) model.Product {
		draft := validProduct(name, price)
		draft["category"], draft["stock"] = category, stock
		return createProduct(t, server, seller.Token, draft)
	}
	lamp := product("Rec lamp", "Electronics", 500, 50)
	bulb := product("Rec bulb", "Food", 50, 50)
	secret := product("Rec secret", "Food", 60, 50)
	near := product("Rec near", "Electronics", 600, 5)
	dear := product("Rec dear", "Electronics", 9000, 5)
	product("Rec sold out", "Electronics", 510, 0)

	buy := func(customer sessionData, key string, items ...model.Product) {
		t.Helper()
		for _, item := range items {
			requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
				map[string]any{"product_id": item.ID.Hex(), "quantity": 1}), http.StatusOK)
		}
		response := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "recommendation-"+key, map[string]any{})
		requireSuccess(t, response, http.StatusOK)
		var checkout checkoutData
		decodeJSON(t, response.Data, &checkout)
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
			map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
	}
	names := func(products []model.Product) []string {
		found := []string{}
		for _, item := range products {
			found = append(found, item.Name)
		}
		return found
	}
	related := func() model.RelatedProducts {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/products/"+lamp.ID.Hex()+"/related", "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var out model.RelatedProducts
		decodeJSON(t, response.Data, &out)
		return out
	}

	first := login(t, server, testCustomerEmail, testPassword)
	const email = "recommend.customer@example.com"
	registerCustomer(t, server, email)
	second := login(t, server, email, testPassword)
	buy(first, "first-checkout", lamp, bulb, secret)
	if got := related().BoughtTogether; len(got) != 0 {
		t.Fatalf("one customer's basket shows: %v", names(got))
	}
	buy(second, "second-checkout", lamp, bulb)

	got := related()
	if !slices.Equal(names(got.BoughtTogether), []string{"Rec bulb"}) ||
		!slices.Equal(names(got.Similar), []string{near.Name, dear.Name}) {
		t.Fatalf("bought together %v, similar %v", names(got.BoughtTogether), names(got.Similar))
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/products/"+model.NewID().Hex()+"/related", "", "", nil),
		http.StatusNotFound, "not_found")

	forUser := func(user sessionData) []string {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/recommendations", user.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var products []model.Product
		decodeJSON(t, response.Data, &products)
		return names(products)
	}
	if got := forUser(second); len(got) != 0 {
		t.Fatalf("without views: %v", got)
	}
	for _, user := range []sessionData{second, seller} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/recently-viewed/"+lamp.ID.Hex(), user.Token, "", nil), http.StatusOK)
	}
	if got := forUser(second); !slices.Equal(got, []string{"Rec bulb", near.Name, dear.Name}) {
		t.Fatalf("after viewing the lamp: %v", got)
	}
	if got := forUser(seller); len(got) != 0 {
		t.Fatalf("a seller is offered their own products: %v", got)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/recommendations", "", "", nil), http.StatusUnauthorized, "unauthorized")
}
