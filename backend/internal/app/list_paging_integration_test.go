//go:build integration

package app_test

import (
	"encoding/json"
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
)

func TestFormerlyUnboundedListsArePaged(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	for i := range 3 {
		createProduct(t, server, seller.Token, validProduct("Paged Lamp "+string(rune('A'+i)), 50))
	}

	pageOf := func(t *testing.T, path, token string) ([]json.RawMessage, model.PageMeta) {
		t.Helper()
		response := server.request(t, http.MethodGet, path, token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var body struct {
			Data []json.RawMessage `json:"data"`
			Meta model.PageMeta    `json:"meta"`
		}
		decodeJSON(t, response.body, &body)
		return body.Data, body.Meta
	}

	all, meta := pageOf(t, "/api/v1/seller/products", seller.Token)
	if meta.Page != 1 || meta.Limit != model.DefaultListLimit || int(meta.Total) != len(all) || len(all) < 3 {
		t.Fatalf("default seller product page: %d items, meta %+v", len(all), meta)
	}
	first, meta := pageOf(t, "/api/v1/seller/products?page=1&limit=2", seller.Token)
	second, meta2 := pageOf(t, "/api/v1/seller/products?page=2&limit=2", seller.Token)
	if len(first) != 2 || !meta.HasNext || meta.HasPrevious || meta2.Page != 2 || !meta2.HasPrevious {
		t.Fatalf("seller product pages: %d/%d items, meta %+v / %+v", len(first), len(second), meta, meta2)
	}
	if string(first[0]) == string(second[0]) {
		t.Fatal("page 2 must not repeat page 1")
	}
	if _, capped := pageOf(t, "/api/v1/admin/users?limit=5000", admin.Token); capped.Limit != model.MaxListLimit {
		t.Fatalf("limit should be capped at %d: %+v", model.MaxListLimit, capped)
	}
	for _, path := range []string{"/api/v1/admin/products?limit=1", "/api/v1/admin/orders", "/api/v1/seller/orders"} {
		token := admin.Token
		if strings.HasPrefix(path, "/api/v1/seller") {
			token = seller.Token
		}
		items, meta := pageOf(t, path, token)
		if items == nil || meta.Page != 1 || len(items) > meta.Limit {
			t.Fatalf("%s: %d items, meta %+v", path, len(items), meta)
		}
	}
	customer := login(t, server, testCustomerEmail, testPassword)
	for _, path := range []string{"/api/v1/orders", "/api/v1/support/tickets", "/api/v1/refund-requests"} {
		items, meta := pageOf(t, path+"?limit=10", customer.Token)
		if items == nil || meta.Limit != 10 {
			t.Fatalf("%s: items %v, meta %+v", path, items, meta)
		}
	}
}

func TestAuthRequestsAreLimitedPerAccount(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.AuthAccountRatePerHour = 1
		cfg.AuthAccountRateBurst = 2
	})
	wrong := map[string]any{"email": "Missing.User@example.com", "password": "not-the-password"}
	for i := range 2 {
		if response := server.request(t, http.MethodPost, "/api/v1/auth/login", "", "", wrong); response.status != http.StatusUnauthorized {
			t.Fatalf("attempt %d: status %d, want 401", i, response.status)
		}
	}
	limited := server.request(t, http.MethodPost, "/api/v1/auth/login", "", "", map[string]any{
		"email": "missing.user@EXAMPLE.com", "password": "still-wrong",
	})
	requireError(t, limited, http.StatusTooManyRequests, "rate_limited")
	if limited.header.Get("Retry-After") == "" {
		t.Fatal("a per-account 429 must carry Retry-After")
	}
	// The same email is limited on the emailed-code endpoints too, with the
	// same answer whether or not the account exists.
	forgot := server.request(t, http.MethodPost, "/api/v1/auth/password/forgot", "", "", map[string]any{
		"email": "missing.user@example.com",
	})
	requireError(t, forgot, http.StatusTooManyRequests, "rate_limited")
	// Another account is unaffected.
	login(t, server, testCustomerEmail, testPassword)
}

func TestFollowAndCouponQuotesAreLimitedPerUser(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.UserActionRatePerHour = 1
		cfg.UserActionRateBurst = 2
	})
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	followPath := "/api/v1/sellers/" + seller.User.ID.Hex() + "/follow"

	requireSuccess(t, server.request(t, http.MethodPut, followPath, customer.Token, "", nil), http.StatusOK)
	requireSuccess(t, server.request(t, http.MethodDelete, followPath, customer.Token, "", nil), http.StatusOK)
	limited := server.request(t, http.MethodPut, followPath, customer.Token, "", nil)
	requireError(t, limited, http.StatusTooManyRequests, "rate_limited")
	if limited.header.Get("Retry-After") != "3600" {
		t.Fatalf("Retry-After = %q, want 3600", limited.header.Get("Retry-After"))
	}

	// Coupon quotes have their own bucket, so follow toggles do not use it up.
	quote := map[string]any{"coupon_code": "NOPE", "items": []any{}}
	for i := range 2 {
		if response := server.request(t, http.MethodPost, "/api/v1/promotions/quote", customer.Token, "", quote); response.status == http.StatusTooManyRequests {
			t.Fatalf("quote %d was limited by the follow bucket", i)
		}
	}
	requireError(t, server.request(t, http.MethodPost, "/api/v1/promotions/quote", customer.Token, "", quote),
		http.StatusTooManyRequests, "rate_limited")

	// The seller's own account still has its full follow allowance.
	other := server.request(t, http.MethodGet, "/api/v1/sellers/"+seller.User.ID.Hex()+"/follow-status", seller.Token, "", nil)
	requireSuccess(t, other, http.StatusOK)
}

func TestSharePagesHaveTheirOwnIPLimit(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.RateLimitRPS = 1
		cfg.RateLimitBurst = 1
	})
	// Share pages answer HTML, so they are fetched without the JSON helper.
	pageStatus := func() int {
		t.Helper()
		response, err := server.client.Get(server.url + "/products/" + model.NewID().Hex())
		if err != nil {
			t.Fatal(err)
		}
		response.Body.Close()
		return response.StatusCode
	}
	if status := pageStatus(); status == http.StatusTooManyRequests {
		t.Fatal("the first share-page request must not be limited")
	}
	if status := pageStatus(); status != http.StatusTooManyRequests {
		t.Fatalf("second share-page request: status %d, want 429", status)
	}
	// The API's per-IP bucket is separate, so crawled links do not spend it.
	requireSuccess(t, server.request(t, http.MethodGet, "/api/v1/products", "", "", nil), http.StatusOK)
}
