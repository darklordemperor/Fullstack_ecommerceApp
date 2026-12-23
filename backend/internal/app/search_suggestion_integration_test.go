//go:build integration

package app_test

import (
	"net/http"
	"net/url"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestSearchSuggestionsCompleteThaiAndEnglishNames(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	for _, name := range []string{"Desk Lamp", "Lamp (small)", "โคมไฟตั้งโต๊ะ"} {
		createProduct(t, server, seller.Token, validProduct(name, 150))
	}
	mine := server.request(t, http.MethodGet, "/api/v1/seller/profile", seller.Token, "", nil)
	requireSuccess(t, mine, http.StatusOK)
	var shop model.SellerProfile
	decodeJSON(t, mine.Data, &shop)

	suggest := func(typed string) model.SearchSuggestions {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/products/suggestions?q="+url.QueryEscape(typed), "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var result model.SearchSuggestions
		decodeJSON(t, response.Data, &result)
		return result
	}
	names := func(products []model.ProductSuggestion) []string {
		list := []string{}
		for _, product := range products {
			list = append(list, product.Name)
		}
		return list
	}

	if got := names(suggest("lAmP").Products); len(got) != 2 || got[0] != "Lamp (small)" {
		t.Errorf("lamp = %q, want both lamps, the one starting with it first", got)
	}
	if got := names(suggest("ไฟตั้ง").Products); len(got) != 1 {
		t.Errorf("inside a Thai word = %q", got)
	}
	// Typed text is never a pattern.
	if got := names(suggest("(small)").Products); len(got) != 1 {
		t.Errorf("brackets = %q", got)
	}
	if got := suggest(".*"); len(got.Products) != 0 || len(got.Shops) != 0 {
		t.Errorf("a pattern matched: %+v", got)
	}
	if got := suggest(shop.ShopName[:3]); len(got.Shops) != 1 || got.Shops[0].Slug != shop.Slug {
		t.Errorf("shops for %q = %+v", shop.ShopName[:3], got.Shops)
	}
}
