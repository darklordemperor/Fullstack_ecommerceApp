//go:build integration

package app_test

import (
	"net/http"
	"slices"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestAdminManagerChangesAnotherAdminsAccess(t *testing.T) {
	server := newIntegrationServer(t)
	manager := login(t, server, testAdminEmail, testPassword)
	created := server.request(t, http.MethodPost, "/api/v1/admin/admin-accounts", manager.Token, "", map[string]any{
		"name": "Ops", "lastname": "Admin", "email": "ops.admin@example.com",
		"password": "AdminPassword123",
	})
	requireSuccess(t, created, http.StatusCreated)
	var opsUser model.User
	decodeJSON(t, created.Data, &opsUser)
	ops := login(t, server, opsUser.Email, "AdminPassword123")
	accessPath := func(id model.ID) string { return "/api/v1/admin/admin-accounts/" + id.Hex() + "/access" }
	body := func(access, password string) map[string]any {
		return map[string]any{"access": access, "reason": "Quarterly access review", "current_password": password}
	}

	// A plain admin cannot manage access, and a manager cannot change their own.
	requireError(t, server.request(t, http.MethodPut, accessPath(manager.User.ID), ops.Token, "", body("none", "AdminPassword123")),
		http.StatusForbidden, "forbidden")
	requireError(t, server.request(t, http.MethodPut, accessPath(manager.User.ID), manager.Token, "", body("admin", testPassword)),
		http.StatusForbidden, "own_admin_access")
	requireError(t, server.request(t, http.MethodPut, accessPath(ops.User.ID), manager.Token, "", body("none", "WrongPassword123")),
		http.StatusBadRequest, "validation_error")
	customer := login(t, server, testCustomerEmail, testPassword)
	requireError(t, server.request(t, http.MethodPut, accessPath(customer.User.ID), manager.Token, "", body("admin", testPassword)),
		http.StatusConflict, "not_an_admin")

	// Promote, then remove access: the former admin's sessions end and admin
	// routes refuse their still-valid access token.
	promoted := server.request(t, http.MethodPut, accessPath(ops.User.ID), manager.Token, "", body("admin_manager", testPassword))
	requireSuccess(t, promoted, http.StatusOK)
	var change model.AdminAccessChange
	decodeJSON(t, promoted.Data, &change)
	if change.PreviousAccess != "admin" || !slices.Equal(change.Role, []string{"admin", "admin_manager"}) {
		t.Fatalf("promotion = %+v", change)
	}
	removed := server.request(t, http.MethodPut, accessPath(ops.User.ID), manager.Token, "", body("none", testPassword))
	requireSuccess(t, removed, http.StatusOK)
	decodeJSON(t, removed.Data, &change)
	if !change.SessionsEnded || !slices.Equal(change.Role, []string{"customer"}) {
		t.Fatalf("removal = %+v", change)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/admin/stats", ops.Token, "", nil),
		http.StatusForbidden, "forbidden")
	refreshed := server.request(t, http.MethodPost, "/api/v1/auth/refresh", "", "", map[string]any{
		"refresh_token": ops.RefreshToken,
	})
	if refreshed.status != http.StatusUnauthorized {
		t.Fatalf("refresh after access removal: status %d, want 401", refreshed.status)
	}
	// The account still signs in as a customer.
	login(t, server, opsUser.Email, "AdminPassword123")

	audit := server.request(t, http.MethodGet, "/api/v1/admin/audit-logs", manager.Token, "", nil)
	requireSuccess(t, audit, http.StatusOK)
	var logs struct {
		Items []model.AdminAuditLog `json:"items"`
	}
	decodeJSON(t, audit.Data, &logs)
	changes := 0
	for _, entry := range logs.Items {
		if entry.Action == "admin_access.changed" && entry.TargetID == ops.User.ID &&
			entry.Metadata["reason"] == "Quarterly access review" {
			changes++
		}
	}
	if changes != 2 {
		t.Fatalf("audited access changes = %d, want 2", changes)
	}
}
