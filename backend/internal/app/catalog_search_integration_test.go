//go:build integration

package app_test

import (
	"net/http"
	"net/url"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// Thai is written without spaces between words, so a word inside a Thai
// product name must still find it.
func TestCatalogSearchFindsThaiWordsInsideUnspacedText(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	shirt := validProduct("เสื้อยืดคอกลมสีขาว", 199)
	shirt["description"] = "ผ้าฝ้ายนุ่มใส่สบาย"
	shirt["category"] = "เสื้อผ้า"
	created := createProduct(t, server, seller.Token, shirt)
	createProduct(t, server, seller.Token, validProduct("กางเกงยีนส์ขายาว", 590))
	createProduct(t, server, seller.Token, validProduct("Cotton Lamp", 90))

	search := func(query string) model.ProductPage {
		t.Helper()
		response := server.request(t, http.MethodGet,
			"/api/v1/products?sort=relevance&search="+url.QueryEscape(query), "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ProductPage
		decodeJSON(t, response.Data, &page)
		return page
	}
	for _, query := range []string{"เสื้อยืด", "คอกลม", "สีขาว", "ฝ้าย", "เสื้อยืด สีขาว"} {
		page := search(query)
		if page.Meta.Total != 1 || page.Items[0].ID != created.ID {
			t.Fatalf("search %q: total %d, items %+v", query, page.Meta.Total, page.Items)
		}
	}
	if page := search("เสื้อยืดสีดำ"); page.Meta.Total != 0 {
		t.Fatalf("a Thai phrase the product does not contain matched %d products", page.Meta.Total)
	}
	// Thai and English terms combine; English keeps word search.
	if page := search("ยีนส์ Lamp"); page.Meta.Total != 0 {
		t.Fatalf("terms from different products must not both match: %d", page.Meta.Total)
	}
	if page := search("lamp"); page.Meta.Total != 1 {
		t.Fatalf("English search: total %d, want 1", page.Meta.Total)
	}
	// Regex metacharacters are literal.
	if page := search("เสื้อ.*"); page.Meta.Total != 0 {
		t.Fatalf("a regex pattern must be matched literally: %d", page.Meta.Total)
	}

	profile := server.request(t, http.MethodPut, "/api/v1/seller/profile", seller.Token, "", map[string]any{
		"description": "ร้านขายเสื้อผ้ามือสองคุณภาพดี", "location": "เชียงใหม่",
	})
	requireSuccess(t, profile, http.StatusOK)
	for _, query := range []string{"มือสอง", "เชียงใหม่"} {
		response := server.request(t, http.MethodGet, "/api/v1/sellers?search="+url.QueryEscape(query), "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var shops model.SellerProfilePage
		decodeJSON(t, response.Data, &shops)
		if shops.Meta.Total != 1 || shops.Items[0].SellerID != seller.User.ID {
			t.Fatalf("shop search %q: total %d", query, shops.Meta.Total)
		}
	}
}
