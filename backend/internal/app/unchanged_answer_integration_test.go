//go:build integration

package app_test

import (
	"io"
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestOrdersThatDidNotChangeAreNotSentAgain(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	_, order := createPaidOrder(t, server, seller, customer, "Unchanged lamp")

	read := func(token, etag string) (int, string, int) {
		t.Helper()
		request, err := http.NewRequest(http.MethodGet, server.url+"/api/v1/orders?view=card", nil)
		if err != nil {
			t.Fatal(err)
		}
		request.Header.Set("Authorization", "Bearer "+token)
		if etag != "" {
			request.Header.Set("If-None-Match", etag)
		}
		response, err := http.DefaultClient.Do(request)
		if err != nil {
			t.Fatal(err)
		}
		defer func() { _ = response.Body.Close() }()
		body, err := io.ReadAll(response.Body)
		if err != nil {
			t.Fatal(err)
		}
		return response.StatusCode, response.Header.Get("ETag"), len(body)
	}

	status, etag, size := read(customer.Token, "")
	if status != http.StatusOK || etag == "" || size == 0 {
		t.Fatalf("first read: status %d, ETag %q, %d bytes", status, etag, size)
	}
	if status, _, size := read(customer.Token, etag); status != http.StatusNotModified || size != 0 {
		t.Fatalf("unchanged read: status %d with %d bytes, want 304 without a body", status, size)
	}
	// Another account's answer is another answer, whatever it sends along.
	if status, _, _ := read(seller.Token, etag); status != http.StatusOK {
		t.Fatalf("another account got status %d", status)
	}

	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+order.ID.Hex()+"/fulfillment",
		seller.Token, "", map[string]any{"status": model.OrderStatusProcessing}), http.StatusOK)
	if status, changed, _ := read(customer.Token, etag); status != http.StatusOK || changed == etag {
		t.Fatalf("after shipping: status %d, ETag changed: %t", status, changed != etag)
	}
}
