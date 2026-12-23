//go:build integration

package app_test

import (
	"crypto/hmac"
	"crypto/sha1"
	"encoding/base32"
	"encoding/binary"
	"fmt"
	"net/http"
	"strings"
	"sync"
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"

	"ecommerce/backend/internal/domain/model"
)

// authenticator is an independent RFC 6238 app: it knows only the key an
// admin would type in.
func authenticator(t *testing.T, key string, at time.Time) string {
	t.Helper()
	secret, err := base32.StdEncoding.WithPadding(base32.NoPadding).DecodeString(key)
	if err != nil {
		t.Fatal(err)
	}
	mac := hmac.New(sha1.New, secret)
	_ = binary.Write(mac, binary.BigEndian, at.Unix()/30)
	sum := mac.Sum(nil)
	part := sum[sum[19]&15:]
	return fmt.Sprintf("%06d", (binary.BigEndian.Uint32(part[:4])&0x7fffffff)%1000000)
}

func TestAdminTwoStepSignIn(t *testing.T) {
	server := newIntegrationServer(t)
	admin := login(t, server, testAdminEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	const settings = "/api/v1/users/me/two-factor"
	post := func(path, token string, body map[string]any) apiResponse {
		t.Helper()
		return server.request(t, http.MethodPost, path, token, "", body)
	}
	signIn := func(code string) apiResponse {
		t.Helper()
		return post("/api/v1/auth/login", "", map[string]any{
			"email": testAdminEmail, "password": testPassword, "two_factor_code": code,
		})
	}

	requireError(t, post(settings+"/setup", customer.Token, map[string]any{"current_password": testPassword}),
		http.StatusForbidden, "forbidden")
	requireError(t, post(settings+"/setup", admin.Token, map[string]any{"current_password": "wrong-password"}),
		http.StatusBadRequest, "validation_error")
	created := post(settings+"/setup", admin.Token, map[string]any{"current_password": testPassword})
	requireSuccess(t, created, http.StatusOK)
	var setup model.TwoFactorSetup
	decodeJSON(t, created.Data, &setup)
	if !strings.Contains(setup.URI, "secret="+setup.Secret) || created.header.Get("Cache-Control") != "no-store" {
		t.Fatalf("setup = %+v, headers %v", setup, created.header)
	}
	// Unfinished, it asks nobody for a code.
	requireSuccess(t, signIn(""), http.StatusOK)

	requireError(t, post(settings+"/enable", admin.Token, map[string]any{"code": "000000"}),
		http.StatusBadRequest, "two_factor_invalid")
	// The previous step's code, so that the current one is still unused.
	enabled := post(settings+"/enable", admin.Token,
		map[string]any{"code": authenticator(t, setup.Secret, time.Now().Add(-30*time.Second))})
	requireSuccess(t, enabled, http.StatusOK)
	var recovery struct {
		Codes []string `json:"recovery_codes"`
	}
	decodeJSON(t, enabled.Data, &recovery)
	if len(recovery.Codes) != 10 {
		t.Fatalf("recovery codes = %v", recovery.Codes)
	}
	var stored bson.Raw
	if err := server.database.Collection("two_factor").FindOne(t.Context(), bson.M{}).Decode(&stored); err != nil {
		t.Fatal(err)
	}
	if text := stored.String(); strings.Contains(text, setup.Secret) || strings.Contains(text, recovery.Codes[0]) {
		t.Fatal("the database must not hold the key or a recovery code in the clear")
	}

	requireError(t, signIn(""), http.StatusUnauthorized, "two_factor_required")
	requireError(t, post("/api/v1/auth/login", "", map[string]any{"email": testAdminEmail, "password": "wrong-password"}),
		http.StatusUnauthorized, "unauthorized")
	requireError(t, signIn("123"), http.StatusBadRequest, "two_factor_invalid")

	// One code signs in once, however many try it together.
	once := func(code string) {
		t.Helper()
		results := make([]int, 4)
		var group sync.WaitGroup
		for i := range results {
			group.Go(func() { results[i] = signIn(code).status })
		}
		group.Wait()
		accepted := 0
		for _, status := range results {
			if status == http.StatusOK {
				accepted++
			}
		}
		if accepted != 1 {
			t.Fatalf("a code signed in %d times: %v", accepted, results)
		}
	}
	once(authenticator(t, setup.Secret, time.Now().Add(30*time.Second)))
	once(strings.ToUpper(recovery.Codes[0]))
	status := server.request(t, http.MethodGet, settings, admin.Token, "", nil)
	requireSuccess(t, status, http.StatusOK)
	var current model.TwoFactorStatus
	decodeJSON(t, status.Data, &current)
	if !current.Enabled || current.RecoveryCodesLeft != 9 {
		t.Fatalf("status = %+v", current)
	}

	// Guessing stops working, even with a right code, until the window ends.
	limited := false
	for range 11 {
		limited = limited || signIn("111111").status == http.StatusTooManyRequests
	}
	if !limited || signIn(recovery.Codes[1]).status != http.StatusTooManyRequests {
		t.Fatal("guessing codes must be stopped")
	}
	if _, err := server.database.Collection("two_factor").UpdateOne(t.Context(), bson.M{},
		bson.M{"$set": bson.M{"attempts_since": time.Now().Add(-16 * time.Minute)}}); err != nil {
		t.Fatal(err)
	}

	requireError(t, post(settings+"/disable", admin.Token,
		map[string]any{"current_password": testPassword, "code": "111111"}), http.StatusBadRequest, "two_factor_invalid")
	requireSuccess(t, post(settings+"/disable", admin.Token,
		map[string]any{"current_password": testPassword, "code": recovery.Codes[1]}), http.StatusOK)
	requireSuccess(t, signIn(""), http.StatusOK)
}

func TestAdminManagerResetsALostAuthenticator(t *testing.T) {
	server := newIntegrationServer(t)
	manager := login(t, server, testAdminEmail, testPassword)
	const email, password = "second.admin@example.com", "SecondAdmin123"
	created := server.request(t, http.MethodPost, "/api/v1/admin/admin-accounts", manager.Token, "", map[string]any{
		"name": "Second", "lastname": "Admin", "email": email, "password": password, "confirm_password": password,
	})
	requireSuccess(t, created, http.StatusCreated)
	second := login(t, server, email, password)
	response := server.request(t, http.MethodPost, "/api/v1/users/me/two-factor/setup", second.Token, "",
		map[string]any{"current_password": password})
	requireSuccess(t, response, http.StatusOK)
	var setup model.TwoFactorSetup
	decodeJSON(t, response.Data, &setup)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/users/me/two-factor/enable", second.Token, "",
		map[string]any{"code": authenticator(t, setup.Secret, time.Now())}), http.StatusOK)

	reset := func(token, id, currentPassword, reason string) apiResponse {
		t.Helper()
		return server.request(t, http.MethodPost, "/api/v1/admin/admin-accounts/"+id+"/two-factor/reset", token, "",
			map[string]any{"current_password": currentPassword, "reason": reason})
	}
	secondID, managerID := second.User.ID.Hex(), manager.User.ID.Hex()
	requireError(t, reset(second.Token, managerID, password, "I would like to"), http.StatusForbidden, "forbidden")
	requireError(t, reset(manager.Token, managerID, testPassword, "my own account"), http.StatusForbidden, "own_admin_access")
	requireError(t, reset(manager.Token, secondID, "wrong-password", "lost their phone"), http.StatusBadRequest, "validation_error")
	requireError(t, reset(manager.Token, secondID, testPassword, "short"), http.StatusBadRequest, "invalid_admin_access")
	requireSuccess(t, reset(manager.Token, secondID, testPassword, "lost their phone"), http.StatusOK)
	login(t, server, email, password)

	for _, action := range []string{"two_factor.enabled", "two_factor.reset"} {
		if count, err := server.database.Collection("admin_audit_logs").CountDocuments(t.Context(),
			bson.M{"action": action}); err != nil || count != 1 {
			t.Fatalf("audit of %s: %d, %v", action, count, err)
		}
	}
}
