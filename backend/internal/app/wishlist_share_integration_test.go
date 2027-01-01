//go:build integration

package app_test

import (
	"io"
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestSharedWishlistShowsProductsOnly(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Shared lamp", 100)).ID.Hex()
	secret := createProduct(t, server, seller.Token, validProduct("Hidden lamp", 100)).ID.Hex()
	for _, id := range []string{lamp, secret} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/wishlist/"+id, customer.Token, "", nil), http.StatusOK)
	}
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/products/"+secret+"/hidden", seller.Token, "", nil), http.StatusOK)
	share := func(method string) *model.WishlistShare {
		t.Helper()
		response := server.request(t, method, "/api/v1/users/me/wishlist-share", customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var share *model.WishlistShare
		decodeJSON(t, response.Data, &share)
		return share
	}
	exported := func() model.PersonalDataExport {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var export model.PersonalDataExport
		decodeJSON(t, response.Data, &export)
		return export
	}
	if share(http.MethodGet) != nil || exported().WishlistSharedSince != nil {
		t.Fatal("a wishlist is private until it is shared")
	}
	first := share(http.MethodPut)
	if first == nil || len(first.Code) != 32 || share(http.MethodPut).Code != first.Code {
		t.Fatalf("share = %+v", first)
	}

	link := "/api/v1/wishlists/" + first.Code
	response := server.request(t, http.MethodGet, link, "", "", nil)
	requireSuccess(t, response, http.StatusOK)
	var cards []model.ProductCard
	decodeJSON(t, response.Data, &cards)
	if len(cards) != 1 || cards[0].ID.Hex() != lamp {
		t.Fatalf("shared wishlist = %+v", cards)
	}
	if cache := response.header.Get("Cache-Control"); !strings.Contains(cache, "no-store") {
		t.Fatalf("Cache-Control = %q", cache)
	}
	page := func(code string) (int, string) {
		t.Helper()
		response, err := server.client.Get(server.url + "/wishlists/" + code)
		if err != nil {
			t.Fatal(err)
		}
		defer response.Body.Close()
		body, err := io.ReadAll(response.Body)
		if err != nil {
			t.Fatal(err)
		}
		return response.StatusCode, string(body)
	}
	status, body := page(first.Code)
	if status != http.StatusOK || !strings.Contains(body, "A shared wishlist") {
		t.Fatalf("page = %d %s", status, body)
	}
	for _, private := range []string{customer.User.ID.Hex(), testCustomerEmail, customer.User.Name} {
		if strings.Contains(string(response.body), private) || strings.Contains(body, private) {
			t.Fatalf("the shared wishlist tells %q", private)
		}
	}
	if export := exported(); export.WishlistSharedSince == nil {
		t.Fatal("the export does not say that the wishlist is shared")
	}

	share(http.MethodDelete)
	requireError(t, server.request(t, http.MethodGet, link, "", "", nil), http.StatusNotFound, "not_found")
	if status, _ := page(first.Code); status != http.StatusNotFound {
		t.Fatalf("page of a link switched off = %d", status)
	}
	if again := share(http.MethodPut); again.Code == first.Code {
		t.Fatal("sharing again must make another link")
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/wishlists/short", "", "", nil), http.StatusNotFound, "not_found")
}
