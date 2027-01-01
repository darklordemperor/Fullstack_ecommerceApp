//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestChangeManyProducts hides, moves and shows products together.
func TestChangeManyProducts(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	path := "/api/v1/seller/products/change"
	ids := []string{}
	for _, name := range []string{"Oak lamp", "Pine lamp", "Birch lamp"} {
		ids = append(ids, createProduct(t, server, seller.Token, validProduct(name, 100)).ID.Hex())
	}
	change := func(body map[string]any) int {
		t.Helper()
		response := server.request(t, http.MethodPost, path, seller.Token, "", body)
		requireSuccess(t, response, http.StatusOK)
		var result struct{ Changed int }
		decodeJSON(t, response.Data, &result)
		return result.Changed
	}
	listed := func(query string) int64 {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/products"+query, "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ProductPage
		decodeJSON(t, response.Data, &page)
		return page.Meta.Total
	}

	requireError(t, server.request(t, http.MethodPost, path, customer.Token, "",
		map[string]any{"product_ids": ids, "hidden": true}), http.StatusForbidden, "forbidden")
	for name, body := range map[string]map[string]any{
		"no products":      {"product_ids": []string{}, "hidden": true},
		"nothing to do":    {"product_ids": ids},
		"two changes":      {"product_ids": ids, "hidden": true, "category": "Food"},
		"unknown category": {"product_ids": ids, "category": "No such thing"},
	} {
		t.Run(name, func(t *testing.T) {
			requireError(t, server.request(t, http.MethodPost, path, seller.Token, "", body),
				http.StatusBadRequest, "invalid_product_change")
		})
	}
	// One product that is not the shop's stops them all.
	requireError(t, server.request(t, http.MethodPost, path, seller.Token, "",
		map[string]any{"product_ids": append([]string{model.NewID().Hex()}, ids...), "hidden": true}),
		http.StatusNotFound, "not_found")
	if got := listed(""); got != 3 {
		t.Fatalf("%d products on sale after a refused change", got)
	}

	if got := change(map[string]any{"product_ids": []string{ids[0], ids[1], ids[1]}, "hidden": true}); got != 2 || listed("") != 1 {
		t.Fatalf("hid %d, %d left", got, listed(""))
	}
	if got := change(map[string]any{"product_ids": ids, "hidden": true}); got != 1 {
		t.Fatalf("hid %d more, want the one still on sale", got)
	}
	if got := change(map[string]any{"product_ids": ids, "category": "Food"}); got != 3 {
		t.Fatalf("moved %d", got)
	}
	if got := change(map[string]any{"product_ids": ids, "hidden": false}); got != 3 || listed("?category=Food") != 3 {
		t.Fatalf("showed %d", got)
	}
}
