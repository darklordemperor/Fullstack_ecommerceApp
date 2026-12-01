//go:build integration

package app_test

import (
	"encoding/json"
	"net/http"
	"net/url"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestAdminListsSearchEveryRecordNotOnlyTheLoadedPage(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)

	teapot := createProduct(t, server, seller.Token, validProduct("Searchable Teapot Alpha", 40))
	createProduct(t, server, seller.Token, validProduct("Searchable Kettle Beta", 40))
	createProduct(t, server, seller.Token, validProduct("Searchable Teapot Gamma", 40))
	_, order := createPaidOrder(t, server, seller, customer, "Searchable Order Lamp")

	type item struct {
		ID           model.ID `json:"id"`
		Name         string   `json:"name"`
		Email        string   `json:"email"`
		CustomerName string   `json:"customer_name"`
	}
	search := func(t *testing.T, list, query string) ([]item, model.PageMeta) {
		t.Helper()
		path := "/api/v1/admin/" + list + "?limit=1&search=" + url.QueryEscape(query)
		response := server.request(t, http.MethodGet, path, admin.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var body struct {
			Data []json.RawMessage `json:"data"`
			Meta model.PageMeta    `json:"meta"`
		}
		decodeJSON(t, response.body, &body)
		items := make([]item, 0, len(body.Data))
		for _, raw := range body.Data {
			var decoded item
			decodeJSON(t, raw, &decoded)
			items = append(items, decoded)
		}
		return items, body.Meta
	}

	// limit=1: the second teapot is on page 2, so a client-side filter of the
	// first page could never count it.
	found, meta := search(t, "products", "TEAPOT")
	if meta.Total != 2 || !meta.HasNext || len(found) != 1 || !strings.Contains(found[0].Name, "Teapot") {
		t.Fatalf("teapot search: %+v, meta %+v", found, meta)
	}
	// Every term must match (in any of the searched fields).
	if found, meta = search(t, "products", "teapot gamma"); meta.Total != 1 || found[0].Name != "Searchable Teapot Gamma" {
		t.Fatalf("two-term search: %+v, meta %+v", found, meta)
	}
	if _, meta = search(t, "products", "integration searchable"); meta.Total != 4 {
		t.Fatalf("category plus name terms: meta %+v, want the 4 created products", meta)
	}
	// Input is literal text, never a regular expression.
	if _, meta = search(t, "products", ".*"); meta.Total != 0 {
		t.Fatalf(`".*" must match only the literal characters: meta %+v`, meta)
	}
	if found, meta = search(t, "products", teapot.ID.Hex()); meta.Total != 1 || found[0].ID != teapot.ID {
		t.Fatalf("product ID search: %+v, meta %+v", found, meta)
	}

	if found, meta = search(t, "users", strings.ToUpper(testCustomerEmail)); meta.Total != 1 || found[0].Email != testCustomerEmail {
		t.Fatalf("user email search: %+v, meta %+v", found, meta)
	}
	if _, meta = search(t, "users", "seller"); meta.Total < 1 {
		t.Fatalf("role search found no seller: meta %+v", meta)
	}

	if found, meta = search(t, "orders", order.ID.Hex()); meta.Total != 1 || found[0].ID != order.ID {
		t.Fatalf("order ID search: %+v, meta %+v", found, meta)
	}
	if _, meta = search(t, "orders", order.CustomerName); meta.Total != 1 {
		t.Fatalf("order customer search %q: meta %+v", order.CustomerName, meta)
	}

	// A blank search lists everything, as before.
	_, all := search(t, "products", "")
	if _, meta = search(t, "products", "   "); all.Total < 4 || meta.Total != all.Total {
		t.Fatalf("blank search: meta %+v, want all %d products", meta, all.Total)
	}
	tooLong := server.request(t, http.MethodGet,
		"/api/v1/admin/users?search="+strings.Repeat("a", model.MaxListSearchLength+1), admin.Token, "", nil)
	requireError(t, tooLong, http.StatusBadRequest, "validation_error")
}
