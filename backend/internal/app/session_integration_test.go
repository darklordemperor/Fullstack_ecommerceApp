//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestSignedInDevices(t *testing.T) {
	const path = "/api/v1/users/me/sessions"
	server := newIntegrationServer(t)
	type tokens struct {
		Token   string `json:"token"`
		Refresh string `json:"refresh_token"`
	}
	send := func(route string, body map[string]any) (int, tokens) {
		t.Helper()
		response := server.request(t, http.MethodPost, "/api/v1/auth/"+route, "", "", body)
		var pair tokens
		if response.status == http.StatusOK {
			decodeJSON(t, response.Data, &pair)
		}
		return response.status, pair
	}
	signIn := func() tokens {
		t.Helper()
		status, pair := send("login", map[string]any{"email": testCustomerEmail, "password": testPassword})
		if status != http.StatusOK {
			t.Fatalf("sign-in: %d", status)
		}
		return pair
	}
	list := func(token string) []model.Session {
		t.Helper()
		response := server.request(t, http.MethodGet, path, token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var sessions []model.Session
		decodeJSON(t, response.Data, &sessions)
		return sessions
	}
	push := func(token, device string) {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", token, "", map[string]any{
			"token": device, "platform": "android",
		}), http.StatusOK)
	}
	pushDevices := func(token string) int {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/users/me/export", token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var data model.PersonalDataExport
		decodeJSON(t, response.Data, &data)
		if len(data.Sessions) != len(list(token)) {
			t.Errorf("export lists %d sessions", len(data.Sessions))
		}
		return len(data.PushDevices)
	}
	refused := func(name string, device tokens) {
		t.Helper()
		requireError(t, server.request(t, http.MethodGet, "/api/v1/users/me", device.Token, "", nil),
			http.StatusUnauthorized, "unauthorized")
		if status, _ := send("refresh", map[string]any{"refresh_token": device.Refresh}); status != http.StatusUnauthorized {
			t.Errorf("%s could renew its token: %d", name, status)
		}
	}

	phone, tablet, laptop := signIn(), signIn(), signIn()
	push(phone.Token, "phone-push")
	push(tablet.Token, "tablet-push")
	sessions := list(phone.Token)
	if len(sessions) != 3 || !sessions[0].Current || sessions[1].Current || sessions[2].Current {
		t.Fatalf("sessions = %+v, want this device first of 3", sessions)
	}
	// Renewing the token keeps the same entry.
	mine := sessions[0].ID
	status, renewed := send("refresh", map[string]any{"refresh_token": phone.Refresh})
	if status != http.StatusOK {
		t.Fatalf("renewal: %d", status)
	}
	phone = renewed
	if sessions = list(phone.Token); len(sessions) != 3 || sessions[0].ID != mine {
		t.Fatalf("after a renewal: %+v, want %s first", sessions, mine.Hex())
	}

	tabletID := list(tablet.Token)[0].ID.Hex()
	seller := login(t, server, testSellerEmail, testPassword)
	requireError(t, server.request(t, http.MethodDelete, path+"/"+tabletID, seller.Token, "", nil), http.StatusNotFound, "not_found")
	requireSuccess(t, server.request(t, http.MethodDelete, path+"/"+tabletID, phone.Token, "", nil), http.StatusOK)
	requireError(t, server.request(t, http.MethodDelete, path+"/"+tabletID, phone.Token, "", nil), http.StatusNotFound, "not_found")
	refused("the tablet", tablet)
	if sessions, devices := list(phone.Token), pushDevices(phone.Token); len(sessions) != 2 || devices != 1 {
		t.Fatalf("%d sessions and %d push devices left, want 2 and 1", len(sessions), devices)
	}

	response := server.request(t, http.MethodDelete, path, phone.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var result struct {
		Ended int `json:"ended"`
	}
	decodeJSON(t, response.Data, &result)
	if result.Ended != 1 {
		t.Errorf("%d devices signed out, want 1", result.Ended)
	}
	refused("the laptop", laptop)
	// The refused tokens were not taken for stolen ones: this device goes on.
	if sessions, devices := list(phone.Token), pushDevices(phone.Token); len(sessions) != 1 || devices != 1 {
		t.Fatalf("%d sessions and %d push devices left, want 1 and 1", len(sessions), devices)
	}
	if status, _ := send("refresh", map[string]any{"refresh_token": phone.Refresh}); status != http.StatusOK {
		t.Errorf("this device was signed out too: %d", status)
	}
}
