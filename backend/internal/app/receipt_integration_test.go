//go:build integration

package app_test

import (
	"bytes"
	"io"
	"net/http"
	"strings"
	"testing"
)

func TestOrderReceiptDownload(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("ไฟตั้งโต๊ะ Receipt Lamp", 120))

	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 2,
	}), http.StatusOK)
	response := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"integration-receipt-checkout-0001", map[string]any{})
	requireSuccess(t, response, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, response.Data, &checkout)
	receiptPath := "/api/v1/orders/" + checkout.OrderIDs[0] + "/receipt"

	// No receipt before the payment succeeds.
	requireError(t, server.request(t, http.MethodGet, receiptPath, customer.Token, "", nil),
		http.StatusConflict, "receipt_unavailable")

	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
		"reference": checkout.Payment.Reference,
	}), http.StatusOK)

	for _, language := range []string{"en", "th"} {
		status, header, body := rawGet(t, server, receiptPath+"?lang="+language, customer.Token)
		if status != http.StatusOK {
			t.Fatalf("%s receipt: status %d: %s", language, status, body)
		}
		if header.Get("Content-Type") != "application/pdf" ||
			!strings.Contains(header.Get("Content-Disposition"), `filename="receipt-`+checkout.OrderIDs[0]+`.pdf"`) ||
			header.Get("Cache-Control") != "private, no-store" {
			t.Fatalf("%s receipt headers: %v", language, header)
		}
		if !bytes.HasPrefix(body, []byte("%PDF-")) || !bytes.HasSuffix(body, []byte("%%EOF\n")) {
			t.Fatalf("%s receipt is not a PDF", language)
		}
	}

	requireError(t, server.request(t, http.MethodGet, receiptPath+"?lang=fr", customer.Token, "", nil),
		http.StatusBadRequest, "validation_error")
	// Another customer cannot tell the order exists.
	registerCustomer(t, server, "receipt-other@example.com")
	other := login(t, server, "receipt-other@example.com", testPassword)
	requireError(t, server.request(t, http.MethodGet, receiptPath, other.Token, "", nil),
		http.StatusNotFound, "not_found")
	if status, _, _ := rawGet(t, server, receiptPath, ""); status != http.StatusUnauthorized {
		t.Fatalf("signed-out receipt status = %d, want 401", status)
	}
}

// rawGet fetches a non-JSON response such as a PDF.
func rawGet(t *testing.T, server *integrationServer, path, token string) (int, http.Header, []byte) {
	t.Helper()
	req, err := http.NewRequestWithContext(t.Context(), http.MethodGet, server.url+path, nil)
	if err != nil {
		t.Fatal(err)
	}
	if token != "" {
		req.Header.Set("Authorization", "Bearer "+token)
	}
	response, err := server.client.Do(req)
	if err != nil {
		t.Fatal(err)
	}
	defer response.Body.Close()
	body, err := io.ReadAll(response.Body)
	if err != nil {
		t.Fatal(err)
	}
	return response.StatusCode, response.Header, body
}
