//go:build integration

package app_test

import (
	"bytes"
	"net/http"
	"strings"
	"testing"
)

func TestSellerOrderFiles(t *testing.T) {
	const exportPath = "/api/v1/seller/orders/export"
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("แก้ว Packed Mug", 120))
	response := server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token,
		"integration-order-files-0001", map[string]any{
			"product_id": product.ID.Hex(), "quantity": 2, "note": " =Leave it at\nthe front desk ",
		})
	requireSuccess(t, response, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, response.Data, &checkout)
	slipPath := "/api/v1/seller/orders/" + checkout.OrderIDs[0] + "/packing-slip"

	requireError(t, server.request(t, http.MethodGet, slipPath, seller.Token, "", nil),
		http.StatusConflict, "packing_slip_unavailable")
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
		"reference": checkout.Payment.Reference,
	}), http.StatusOK)

	status, header, body := rawGet(t, server, slipPath+"?lang=th", seller.Token)
	if status != http.StatusOK || header.Get("Content-Type") != "application/pdf" ||
		header.Get("Cache-Control") != "private, no-store" || !bytes.HasPrefix(body, []byte("%PDF-")) {
		t.Fatalf("slip: status %d, headers %v", status, header)
	}
	status, header, body = rawGet(t, server, exportPath, seller.Token)
	if status != http.StatusOK || header.Get("Content-Type") != "text/csv; charset=utf-8" ||
		header.Get("Cache-Control") != "private, no-store" ||
		!strings.Contains(header.Get("Content-Disposition"), ".csv") {
		t.Fatalf("export: status %d, headers %v", status, header)
	}
	if lines := strings.Split(strings.TrimSpace(string(body)), "\n"); len(lines) != 2 ||
		!strings.Contains(lines[1], checkout.OrderIDs[0]) || !strings.Contains(lines[1], "แก้ว Packed Mug,,,2,120.00,240.00") ||
		!strings.HasSuffix(strings.TrimSpace(lines[1]), ",'=Leave it at the front desk,0.00") {
		t.Fatalf("export = %q", lines)
	}
	// From the cart, each shop gets its own note; others are left out.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	}), http.StatusOK)
	checkoutWith := func(key, note string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, key, map[string]any{
			"notes": []map[string]any{
				{"seller_id": product.SellerID.Hex(), "note": note},
				{"seller_id": product.ID.Hex(), "note": "for nobody"},
			},
		})
	}
	requireError(t, checkoutWith("integration-order-note-0001", strings.Repeat("x", 301)),
		http.StatusBadRequest, "invalid_order_note")
	response = checkoutWith("integration-order-note-0002", "Gift, no invoice please")
	requireSuccess(t, response, http.StatusOK)
	decodeJSON(t, response.Data, &checkout)
	response = server.request(t, http.MethodGet, "/api/v1/orders/"+checkout.OrderIDs[0], customer.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	if !strings.Contains(string(response.Data), `"customer_note":"Gift, no invoice please"`) {
		t.Fatalf("order = %s", response.Data)
	}

	// Days without orders give a file with only its titles.
	if _, _, body := rawGet(t, server, exportPath+"?from=2020-01-01&to=2020-01-31", seller.Token); bytes.Count(body, []byte("\n")) != 1 {
		t.Fatalf("empty export = %q", body)
	}
	requireError(t, server.request(t, http.MethodGet, exportPath+"?from=2026-12-31&to=2026-12-01", seller.Token, "", nil),
		http.StatusBadRequest, "invalid_sales_range")
	for _, path := range []string{slipPath, exportPath} {
		requireError(t, server.request(t, http.MethodGet, path, customer.Token, "", nil), http.StatusForbidden, "forbidden")
	}
}
