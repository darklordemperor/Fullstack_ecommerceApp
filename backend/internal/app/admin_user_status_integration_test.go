//go:build integration

package app_test

import (
	"encoding/json"
	"net/http"
	"slices"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestAdminUserStatusFilterAppliesBeforePaging(t *testing.T) {
	server := newIntegrationServer(t)
	admin := login(t, server, testAdminEmail, testPassword)
	banned := registerCustomer(t, server, "status.banned@example.com")
	ban := server.request(t, http.MethodPut, "/api/v1/admin/users/"+banned.ID.Hex()+"/ban",
		admin.Token, "", map[string]any{"banned": true})
	requireSuccess(t, ban, http.StatusOK)

	type user struct {
		Email  string   `json:"email"`
		Role   []string `json:"role"`
		Banned bool     `json:"banned"`
	}
	list := func(t *testing.T, query string) ([]user, model.PageMeta) {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/admin/users?"+query, admin.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var body struct {
			Data []json.RawMessage `json:"data"`
			Meta model.PageMeta    `json:"meta"`
		}
		decodeJSON(t, response.body, &body)
		users := make([]user, 0, len(body.Data))
		for _, raw := range body.Data {
			var decoded user
			decodeJSON(t, raw, &decoded)
			users = append(users, decoded)
		}
		return users, body.Meta
	}

	_, all := list(t, "limit=1")
	// limit=1: matches beyond the first page still count in meta.total.
	if found, meta := list(t, "status=banned&limit=1"); meta.Total != 1 || found[0].Email != banned.Email || !found[0].Banned {
		t.Fatalf("banned filter: %+v, meta %+v", found, meta)
	}
	active, meta := list(t, "status=ACTIVE")
	if meta.Total != all.Total-1 {
		t.Fatalf("active filter: total %d, want every account but the banned one (%d)", meta.Total, all.Total-1)
	}
	for _, account := range active {
		if account.Banned {
			t.Fatalf("active filter returned banned %s", account.Email)
		}
	}
	admins, meta := list(t, "status=admin")
	if meta.Total < 1 {
		t.Fatalf("admin filter found no admin: meta %+v", meta)
	}
	for _, account := range admins {
		if !slices.Contains(account.Role, "admin") {
			t.Fatalf("admin filter returned %s with roles %v", account.Email, account.Role)
		}
	}
	// Status and search narrow together.
	if _, meta = list(t, "status=active&search=status.banned"); meta.Total != 0 {
		t.Fatalf("active + banned user's email: meta %+v, want no match", meta)
	}
	if _, meta = list(t, "status=all"); meta.Total != all.Total {
		t.Fatalf("status=all: meta %+v, want %d", meta, all.Total)
	}
	unknown := server.request(t, http.MethodGet, "/api/v1/admin/users?status=sellers", admin.Token, "", nil)
	requireError(t, unknown, http.StatusBadRequest, "validation_error")
}
