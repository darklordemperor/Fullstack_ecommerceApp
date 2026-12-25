//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestNewSignInNotice tells an account of a device it does not know, in the
// app and by email, and stays quiet for the first one and for known ones.
func TestNewSignInNotice(t *testing.T) {
	server := newIntegrationServer(t)
	const email = "careful@example.com"
	userID := registerCustomer(t, server, email).ID
	users := server.database.Collection("users")
	if _, err := users.UpdateOne(t.Context(), bson.M{"_id": userID}, bson.M{"$set": bson.M{"email_verified": true}}); err != nil {
		t.Fatal(err)
	}
	signIn := func(device, password string) int {
		t.Helper()
		request, err := http.NewRequestWithContext(t.Context(), http.MethodPost, server.url+"/api/v1/auth/login",
			strings.NewReader(`{"email":"`+email+`","password":"`+password+`"}`))
		if err != nil {
			t.Fatal(err)
		}
		request.Header.Set("Content-Type", "application/json")
		request.Header.Set("X-Device-Name", device)
		response, err := http.DefaultClient.Do(request)
		if err != nil {
			t.Fatal(err)
		}
		defer response.Body.Close()
		return response.StatusCode
	}
	stop := runWorkers(t, server)
	defer stop()
	for _, device := range []string{"Pixel 10", "Pixel 10", "https://evil.example Laptop", "Pixel 10", "https://evil.example Laptop"} {
		if status := signIn(device, testPassword); status != http.StatusOK {
			t.Fatalf("sign-in on %s: %d", device, status)
		}
	}
	if status := signIn("Another phone", "wrong-password"); status != http.StatusUnauthorized {
		t.Fatalf("wrong password: %d", status)
	}

	waitForEmail(t, server, email, "New sign-in to your account / มีการเข้าสู่ระบบใหม่ในบัญชีของคุณ",
		"Device: https evil example Laptop")
	session := login(t, server, email, testPassword) // The test client names no device: one more unknown.
	response := server.request(t, http.MethodGet, "/api/v1/notifications", session.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var page model.NotificationPage
	decodeJSON(t, response.Data, &page)
	if len(page.Items) != 2 || page.Items[0].Data["device"] != "" || page.Items[1].Data["device"] != "https evil example Laptop" {
		t.Fatalf("notifications = %+v", page.Items)
	}

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", session.Token, "", nil)
	requireSuccess(t, export, http.StatusOK)
	var data model.PersonalDataExport
	decodeJSON(t, export.Data, &data)
	if len(data.KnownDevices) != 3 {
		t.Fatalf("exported devices = %+v", data.KnownDevices)
	}
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", session.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	if left, err := users.CountDocuments(t.Context(), bson.M{"known_devices": bson.M{"$exists": true}, "_id": userID}); err != nil || left != 0 {
		t.Fatalf("devices left after deletion: %d, %v", left, err)
	}
}

// TestSignInNoticeForOlderAccounts trusts the devices an account was signed in
// on before devices were remembered, but no other.
func TestSignInNoticeForOlderAccounts(t *testing.T) {
	server := newIntegrationServer(t)
	login(t, server, testCustomerEmail, testPassword)
	users := server.database.Collection("users")
	if _, err := users.UpdateMany(t.Context(), bson.M{}, bson.M{"$unset": bson.M{"known_devices": ""}}); err != nil {
		t.Fatal(err)
	}
	session := login(t, server, testCustomerEmail, testPassword)
	if got := countNotifications(t, server, session.Token, model.NotificationTypeNewSignIn); got != 0 {
		t.Fatalf("%d notices for a device that was signed in already", got)
	}
}
