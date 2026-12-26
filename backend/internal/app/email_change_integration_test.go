//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestChangeEmailAddress moves an account to another address: only with the
// password and the code mailed there, and the old address is told.
func TestChangeEmailAddress(t *testing.T) {
	server := newIntegrationServer(t)
	const before, after = "moving.house@example.com", "moved.house@example.com"
	userID := registerCustomer(t, server, before).ID
	registerCustomer(t, server, "neighbour@example.com")
	if _, err := server.database.Collection("users").UpdateOne(
		t.Context(), bson.M{"_id": userID}, bson.M{"$set": bson.M{"email_verified": true}},
	); err != nil {
		t.Fatal(err)
	}
	session := login(t, server, before, testPassword)
	ask := func(email, password string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/users/me/email/change", session.Token, "",
			map[string]any{"new_email": email, "password": password})
	}
	confirm := func(code string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/users/me/email/change/confirm", session.Token, "",
			map[string]any{"code": code})
	}
	requireError(t, ask(after, "Wr0ng-Password"), http.StatusBadRequest, "validation_error")
	requireError(t, ask("not-an-address", testPassword), http.StatusBadRequest, "validation_error")
	requireError(t, ask(before, testPassword), http.StatusBadRequest, "validation_error")
	requireError(t, ask("neighbour@example.com", testPassword), http.StatusConflict, "conflict")
	requireSuccess(t, ask(after, testPassword), http.StatusAccepted)
	requireError(t, ask("another@example.com", testPassword), http.StatusTooManyRequests, "rate_limited")
	code := server.emails.latestCode(t, after)
	wrong := "000000"
	if code == wrong {
		wrong = "111111"
	}
	requireError(t, confirm(wrong), http.StatusBadRequest, "validation_error")

	stop := runWorkers(t, server)
	defer stop()
	changed := confirm(code)
	requireSuccess(t, changed, http.StatusOK)
	assertSensitiveFieldsAbsent(t, changed.Data)
	var user model.User
	decodeJSON(t, changed.Data, &user)
	if user.Email != after || !user.EmailVerified {
		t.Fatalf("user = %+v", user)
	}
	requireError(t, confirm(code), http.StatusBadRequest, "validation_error")
	waitForEmail(t, server, before, "Your account's email address was changed / อีเมลของบัญชีคุณถูกเปลี่ยน", "New address: m***@example.com")
	if count := countNotifications(t, server, session.Token, model.NotificationTypeEmailChanged); count != 1 {
		t.Fatalf("%d notices in the app", count)
	}

	requireError(t, server.request(t, http.MethodPost, "/api/v1/auth/login", "", "",
		map[string]any{"email": before, "password": testPassword}), http.StatusUnauthorized, "unauthorized")
	login(t, server, after, testPassword)
	registerCustomer(t, server, before) // The old address is free again.
}
