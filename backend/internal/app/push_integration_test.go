//go:build integration

package app_test

import (
	"net/http"
	"net/url"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func fastPushLogConfig(cfg *config.Config) {
	cfg.PushProvider = "log"
	cfg.PushSweepInterval = 50 * time.Millisecond
	cfg.RestockAlertSweepInterval = 50 * time.Millisecond
}

func TestPushTokensPreferencesWorkerExportAndErasure(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastPushLogConfig)
	seller := login(t, server, testSellerEmail, testPassword)
	firstUser := registerCustomer(t, server, "push.first@example.com")
	first := login(t, server, firstUser.Email, testPassword)
	secondUser := registerCustomer(t, server, "push.second@example.com")
	second := login(t, server, secondUser.Email, testPassword)

	// Invalid token / platform rejected.
	requireError(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", first.Token, "", map[string]any{
		"token": "", "platform": "android",
	}), http.StatusBadRequest, "invalid_push_token")
	requireError(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", first.Token, "", map[string]any{
		"token": "abc", "platform": "windows",
	}), http.StatusBadRequest, "invalid_push_token")

	// Default preferences are all enabled; partial PUT is rejected.
	prefResp := server.request(t, http.MethodGet, "/api/v1/users/me/notification-preferences", first.Token, "", nil)
	requireSuccess(t, prefResp, http.StatusOK)
	var prefs model.NotificationPreferences
	decodeJSON(t, prefResp.Data, &prefs)
	if !prefs.Orders || !prefs.StockAlerts || !prefs.Questions || !prefs.Shops {
		t.Fatalf("default prefs = %+v", prefs)
	}
	requireError(t, server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", first.Token, "", map[string]any{
		"orders": true,
	}), http.StatusBadRequest, "validation_error")

	// Register a colon-bearing FCM token on first, then move it to second.
	const sharedToken = "fcm:device-token:12345"
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", first.Token, "", map[string]any{
		"token": sharedToken, "platform": "android",
	}), http.StatusOK)
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", second.Token, "", map[string]any{
		"token": sharedToken, "platform": "ios",
	}), http.StatusOK)

	firstCount, err := server.database.Collection("push_tokens").CountDocuments(t.Context(), bson.M{"user_id": firstUser.ID})
	if err != nil || firstCount != 0 {
		t.Fatalf("first user tokens after transfer = %d, %v", firstCount, err)
	}
	secondCount, err := server.database.Collection("push_tokens").CountDocuments(t.Context(), bson.M{"user_id": secondUser.ID})
	if err != nil || secondCount != 1 {
		t.Fatalf("second user tokens after transfer = %d, %v", secondCount, err)
	}

	// Newer apps register a Firebase Installation ID; older apps omit the kind
	// and are stored as registration tokens.
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", first.Token, "", map[string]any{
		"token": "fid-installation-1", "platform": "android", "kind": "fid",
	}), http.StatusOK)
	requireError(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", first.Token, "", map[string]any{
		"token": "x", "platform": "android", "kind": "apns",
	}), http.StatusBadRequest, "invalid_push_token")
	for token, kind := range map[string]string{"fid-installation-1": model.PushKindFID, sharedToken: model.PushKindToken} {
		var stored struct {
			Kind string `bson:"kind"`
		}
		if err := server.database.Collection("push_tokens").FindOne(t.Context(), bson.M{"token": token}).Decode(&stored); err != nil {
			t.Fatalf("find %s: %v", token, err)
		}
		if stored.Kind != kind {
			t.Fatalf("%s kind = %q, want %q", token, stored.Kind, kind)
		}
	}
	if _, err := server.database.Collection("push_tokens").DeleteOne(t.Context(), bson.M{"token": "fid-installation-1"}); err != nil {
		t.Fatal(err)
	}

	// Register a separate token for first, and turn off stock_alerts for second.
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", first.Token, "", map[string]any{
		"token": "fcm:first-only:999", "platform": "android",
	}), http.StatusOK)
	saveResp := server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", second.Token, "", map[string]any{
		"orders": true, "stock_alerts": false, "questions": true, "shops": true,
	})
	requireSuccess(t, saveResp, http.StatusOK)
	decodeJSON(t, saveResp.Data, &prefs)
	if prefs.StockAlerts {
		t.Fatalf("expected stock_alerts=false, got %+v", prefs)
	}

	// Trigger back-in-stock notifications for both customers and run workers:
	// first should transition to push_state=sent, second to push_state=skipped.
	draft := validProduct("Push Lamp", 590)
	draft["stock"] = 0
	lamp := createProduct(t, server, seller.Token, draft)
	for _, session := range []sessionData{first, second} {
		requireSuccess(t, server.request(t, http.MethodPut,
			"/api/v1/products/"+lamp.ID.Hex()+"/restock-alert", session.Token, "", nil), http.StatusOK)
	}
	restocked := validProduct("Push Lamp", 590)
	restocked["stock"] = 2
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+lamp.ID.Hex(), seller.Token, "", restocked), http.StatusOK)

	stop := runWorkers(t, server)
	defer stop()

	waitForPushState(t, server, firstUser.ID, model.NotificationTypeBackInStock, model.PushStateSent)
	waitForPushState(t, server, secondUser.ID, model.NotificationTypeBackInStock, model.PushStateSkipped)

	// Export format v4 includes push_devices (without raw token) and push_preferences.
	exportResp := server.request(t, http.MethodGet, "/api/v1/users/me/export", second.Token, "", nil)
	requireSuccess(t, exportResp, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, exportResp.Data, &export)
	if export.FormatVersion != model.DataExportFormatVersion || len(export.PushDevices) != 1 ||
		export.PushDevices[0].Platform != model.PushPlatformIOS || export.PushDevices[0].Token != "" ||
		export.PushPreferences.StockAlerts {
		t.Fatalf("unexpected push export: format=%d devices=%+v prefs=%+v",
			export.FormatVersion, export.PushDevices, export.PushPreferences)
	}

	// Remove device via URL-encoded path parameter.
	requireSuccess(t, server.request(t, http.MethodDelete,
		"/api/v1/users/me/push-tokens/"+url.PathEscape(sharedToken), second.Token, "", nil), http.StatusOK)
	secondCount, err = server.database.Collection("push_tokens").CountDocuments(t.Context(), bson.M{"user_id": secondUser.ID})
	if err != nil || secondCount != 0 {
		t.Fatalf("second user tokens after delete = %d, %v", secondCount, err)
	}

	// Re-register a token on second, then delete the account and confirm erasure.
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", second.Token, "", map[string]any{
		"token": "fcm:erase-me:1", "platform": "android",
	}), http.StatusOK)
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", second.Token, "", map[string]any{
		"password": testPassword,
	}), http.StatusOK)
	for _, collection := range []string{"push_tokens", "notification_preferences"} {
		remaining, err := server.database.Collection(collection).CountDocuments(t.Context(), bson.M{"user_id": secondUser.ID})
		if err != nil || remaining != 0 {
			t.Fatalf("%s after account deletion = %d, %v", collection, remaining, err)
		}
	}
}

func waitForPushState(
	t *testing.T,
	server *integrationServer,
	userID model.ID,
	kind, wantState string,
) {
	t.Helper()
	deadline := time.Now().Add(5 * time.Second)
	for {
		var doc struct {
			PushState string `bson:"push_state"`
		}
		err := server.database.Collection("notifications").FindOne(t.Context(), bson.M{
			"user_id": userID, "type": kind,
		}).Decode(&doc)
		if err == nil && doc.PushState == wantState {
			return
		}
		if time.Now().After(deadline) {
			t.Fatalf("notification for %s (%s) push_state = %q (err=%v), want %q",
				userID.Hex(), kind, doc.PushState, err, wantState)
		}
		time.Sleep(50 * time.Millisecond)
	}
}
