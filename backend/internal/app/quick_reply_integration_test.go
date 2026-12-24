//go:build integration

package app_test

import (
	"net/http"
	"slices"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestQuickRepliesBelongToTheShop(t *testing.T) {
	const path = "/api/v1/seller/quick-replies"
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	read := func(response apiResponse) []string {
		t.Helper()
		requireSuccess(t, response, http.StatusOK)
		var replies []string
		decodeJSON(t, response.Data, &replies)
		return replies
	}
	if replies := read(server.request(t, http.MethodGet, path, seller.Token, "", nil)); replies == nil || len(replies) != 0 {
		t.Fatalf("a new shop's replies = %#v, want []", replies)
	}
	want := []string{"Yes, it is in stock.", "เราส่งของทุกวันจันทร์"}
	if replies := read(server.request(t, http.MethodPut, path, seller.Token, "", map[string]any{"replies": want})); !slices.Equal(replies, want) {
		t.Fatalf("saved = %q", replies)
	}
	for _, body := range []map[string]any{{}, {"replies": []string{"ok", " "}}} {
		requireError(t, server.request(t, http.MethodPut, path, seller.Token, "", body), http.StatusBadRequest, "validation_error")
	}
	if replies := read(server.request(t, http.MethodGet, path, seller.Token, "", nil)); !slices.Equal(replies, want) {
		t.Fatalf("after refused saves = %q", replies)
	}
	requireError(t, server.request(t, http.MethodGet, path, customer.Token, "", nil), http.StatusForbidden, "forbidden")

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", seller.Token, "", nil)
	requireSuccess(t, export, http.StatusOK)
	var data model.PersonalDataExport
	decodeJSON(t, export.Data, &data)
	if !slices.Equal(data.QuickReplies, want) {
		t.Errorf("export = %q", data.QuickReplies)
	}
	if replies := read(server.request(t, http.MethodPut, path, seller.Token, "", map[string]any{"replies": []string{}})); len(replies) != 0 {
		t.Fatalf("cleared = %q", replies)
	}
}
