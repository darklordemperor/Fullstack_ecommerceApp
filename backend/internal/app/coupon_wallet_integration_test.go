//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

// A customer keeps a shop's voucher, is told about it at checkout and sees it
// as used after the order.
func TestSavedVoucherIsSuggestedUntilItIsUsed(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Wallet Lamp", 500))
	now := time.Now().UTC()
	createVoucher := func(code string, percent int, visibility string) string {
		t.Helper()
		created := server.request(t, http.MethodPost, "/api/v1/seller/coupons", seller.Token, "", map[string]any{
			"code": code, "description": code, "discount_type": "percent", "discount_value": percent,
			"status": "active", "visibility": visibility, "per_user_limit": 1,
			"starts_at": now.Add(-time.Hour), "ends_at": now.Add(24 * time.Hour),
		})
		requireSuccess(t, created, http.StatusCreated)
		var coupon model.Coupon
		decodeJSON(t, created.Data, &coupon)
		return coupon.ID.Hex()
	}
	small, large := createVoucher("SAVE10", 10, "public"), createVoucher("SAVE20", 20, "public")
	followers := createVoucher("FANS50", 50, "followers")
	const path = "/api/v1/users/me/vouchers"
	for _, id := range []string{small, large, large} {
		requireSuccess(t, server.request(t, http.MethodPut, path+"/"+id, customer.Token, "", nil), http.StatusOK)
	}
	requireError(t, server.request(t, http.MethodPut, path+"/"+followers, customer.Token, "", nil),
		http.StatusNotFound, "not_found")

	wallet := func() map[string]model.WalletVoucher {
		t.Helper()
		response := server.request(t, http.MethodGet, path, customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var vouchers []model.WalletVoucher
		decodeJSON(t, response.Data, &vouchers)
		byCode := make(map[string]model.WalletVoucher, len(vouchers))
		for _, voucher := range vouchers {
			byCode[voucher.Code] = voucher
		}
		if len(byCode) != len(vouchers) {
			t.Fatalf("a voucher is listed twice: %+v", vouchers)
		}
		return byCode
	}
	if saved := wallet(); len(saved) != 2 || saved["SAVE20"].State != model.WalletVoucherReady ||
		saved["SAVE20"].ShopName == "" || saved["SAVE20"].SellerID.IsZero() {
		t.Fatalf("wallet = %+v", saved)
	}

	suggest := func() *model.VoucherSuggestion {
		t.Helper()
		response := server.request(t, http.MethodPost, "/api/v1/promotions/suggestion", customer.Token, "",
			map[string]any{"lines": []map[string]any{{"product_id": product.ID.Hex(), "quantity": 1}}})
		requireSuccess(t, response, http.StatusOK)
		var suggestion *model.VoucherSuggestion
		decodeJSON(t, response.Data, &suggestion)
		return suggestion
	}
	if best := suggest(); best == nil || best.Voucher.Code != "SAVE20" || best.DiscountSatang != 10_000 {
		t.Fatalf("suggestion = %+v", best)
	}

	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	}), http.StatusOK)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"wallet-voucher-checkout-1", map[string]any{"seller_coupon_code": "SAVE20"}), http.StatusOK)
	if state := wallet()["SAVE20"].State; state != model.WalletVoucherUsed {
		t.Fatalf("after the order the voucher is %q", state)
	}
	if best := suggest(); best == nil || best.Voucher.Code != "SAVE10" {
		t.Fatalf("second suggestion = %+v", best)
	}

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
	requireSuccess(t, export, http.StatusOK)
	var exported model.PersonalDataExport
	decodeJSON(t, export.Data, &exported)
	if len(exported.SavedVouchers) != 2 || exported.SavedVouchers[0].Code != "SAVE10" ||
		exported.SavedVouchers[0].CreatedAt.IsZero() {
		t.Fatalf("exported vouchers = %+v", exported.SavedVouchers)
	}

	requireSuccess(t, server.request(t, http.MethodDelete, path+"/"+small, customer.Token, "", nil), http.StatusOK)
	if saved := wallet(); len(saved) != 1 {
		t.Fatalf("wallet after removing = %+v", saved)
	}
	if best := suggest(); best != nil {
		t.Fatalf("nothing is left, got %+v", best)
	}
}
