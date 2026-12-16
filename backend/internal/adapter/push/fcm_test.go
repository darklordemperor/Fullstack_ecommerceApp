package push

import (
	"context"
	"crypto/rand"
	"crypto/rsa"
	"crypto/x509"
	"encoding/json"
	"encoding/pem"
	"errors"
	"fmt"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync/atomic"
	"testing"

	"ecommerce/backend/internal/adapter/resilience"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func testServiceAccountJSON(t *testing.T, tokenURL string) []byte {
	t.Helper()
	key, err := rsa.GenerateKey(rand.Reader, 2048)
	if err != nil {
		t.Fatalf("generate rsa key: %v", err)
	}
	pemBytes := pem.EncodeToMemory(&pem.Block{
		Type:  "RSA PRIVATE KEY",
		Bytes: x509.MarshalPKCS1PrivateKey(key),
	})
	raw, err := json.Marshal(map[string]string{
		"type":         "service_account",
		"project_id":   "test-project",
		"private_key":  string(pemBytes),
		"client_email": "push@test-project.iam.gserviceaccount.com",
		"token_uri":    tokenURL,
	})
	if err != nil {
		t.Fatalf("marshal service account: %v", err)
	}
	return raw
}

func TestNewFCMSenderValidatesInputs(t *testing.T) {
	if _, err := NewFCMSender(context.Background(), "", []byte("{}")); err == nil {
		t.Fatal("expected empty project id to fail")
	}
	if _, err := NewFCMSender(context.Background(), "proj", []byte("not-json")); err == nil {
		t.Fatal("expected invalid service account json to fail")
	}
}

func TestFCMSenderSendOutcomes(t *testing.T) {
	tests := []struct {
		name         string
		status       int
		responseBody string
		wantErr      bool
		wantRejected bool
	}{
		{
			name:         "success",
			status:       http.StatusOK,
			responseBody: `{"name":"projects/shop-proj/messages/1"}`,
		},
		{
			name:   "unregistered rejects token",
			status: http.StatusNotFound,
			responseBody: `{"error":{"status":"NOT_FOUND","message":"Requested entity was not found.",` +
				`"details":[{"@type":"type.googleapis.com/google.firebase.fcm.v1.FcmError","errorCode":"UNREGISTERED"}]}}`,
			wantErr:      true,
			wantRejected: true,
		},
		{
			name:   "invalid argument rejects token",
			status: http.StatusBadRequest,
			responseBody: `{"error":{"status":"INVALID_ARGUMENT","message":"The registration token is not valid.",` +
				`"details":[{"@type":"type.googleapis.com/google.firebase.fcm.v1.FcmError","errorCode":"INVALID_ARGUMENT"}]}}`,
			wantErr:      true,
			wantRejected: true,
		},
		{
			name:         "404 without details rejects token",
			status:       http.StatusNotFound,
			responseBody: `{"error":{"status":"NOT_FOUND","message":"not found"}}`,
			wantErr:      true,
			wantRejected: true,
		},
		{
			name:         "503 is transient",
			status:       http.StatusServiceUnavailable,
			responseBody: `{"error":{"status":"UNAVAILABLE","message":"try again"}}`,
			wantErr:      true,
			wantRejected: false,
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			var gotPath, gotAuth string
			var gotPayload fcmRequest
			server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
				if r.URL.Path == "/token" {
					w.Header().Set("Content-Type", "application/json")
					_, _ = w.Write([]byte(`{"access_token":"fake-token","token_type":"Bearer","expires_in":3600}`))
					return
				}
				gotPath = r.URL.Path
				gotAuth = r.Header.Get("Authorization")
				if err := json.NewDecoder(r.Body).Decode(&gotPayload); err != nil {
					t.Errorf("decode request body: %v", err)
				}
				w.Header().Set("Content-Type", "application/json")
				w.WriteHeader(tt.status)
				_, _ = w.Write([]byte(tt.responseBody))
			}))
			defer server.Close()

			sa := testServiceAccountJSON(t, server.URL+"/token")
			sender, err := NewFCMSender(context.Background(), "shop-proj", sa, WithFCMBaseURL(server.URL))
			if err != nil {
				t.Fatalf("NewFCMSender: %v", err)
			}

			err = sender.Send(context.Background(), model.PushToken{Token: "dev:token-1", Kind: model.PushKindToken}, model.PushMessage{
				Title: "Order shipped",
				Body:  "Parcel is on the way",
				Data:  map[string]string{"type": "shipment", "order_id": "ord-1"},
			})
			if (err != nil) != tt.wantErr {
				t.Fatalf("Send err = %v, wantErr %v", err, tt.wantErr)
			}
			if errors.Is(err, domain.ErrPushTokenRejected) != tt.wantRejected {
				t.Fatalf("ErrPushTokenRejected = %v (err=%v), want %v",
					errors.Is(err, domain.ErrPushTokenRejected), err, tt.wantRejected)
			}
			if gotPath != "/v1/projects/shop-proj/messages:send" {
				t.Fatalf("path = %q", gotPath)
			}
			if !strings.HasPrefix(gotAuth, "Bearer ") {
				t.Fatalf("authorization header = %q", gotAuth)
			}
			if gotPayload.Message.Token != "dev:token-1" ||
				gotPayload.Message.Notification.Title != "Order shipped" ||
				gotPayload.Message.Notification.Body != "Parcel is on the way" ||
				gotPayload.Message.Data["order_id"] != "ord-1" ||
				gotPayload.Message.Android.Priority != "HIGH" {
				t.Fatalf("unexpected payload: %+v", gotPayload)
			}
		})
	}
}

func TestLogSenderSucceeds(t *testing.T) {
	if err := (LogSender{}).Send(context.Background(), model.PushToken{Token: "short"}, model.PushMessage{
		Title: "Hello", Body: "World", Data: map[string]string{"type": "payment"},
	}); err != nil {
		t.Fatalf("LogSender.Send short: %v", err)
	}
	if err := (LogSender{}).Send(context.Background(), model.PushToken{Token: "long-device-token-123456", Kind: model.PushKindFID}, model.PushMessage{
		Title: "Hello", Body: "World", Data: map[string]string{"type": "payment"},
	}); err != nil {
		t.Fatalf("LogSender.Send long: %v", err)
	}
}

// TestFCMSenderTargetsInstallationIDs checks an installation ID goes out as
// message.fid, never as the deprecated message.token.
func TestFCMSenderTargetsInstallationIDs(t *testing.T) {
	var raw map[string]map[string]any
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/token" {
			w.Header().Set("Content-Type", "application/json")
			_, _ = w.Write([]byte(`{"access_token":"fake-token","token_type":"Bearer","expires_in":3600}`))
			return
		}
		if err := json.NewDecoder(r.Body).Decode(&raw); err != nil {
			t.Errorf("decode request body: %v", err)
		}
		w.Header().Set("Content-Type", "application/json")
		_, _ = w.Write([]byte(`{"name":"projects/shop-proj/messages/1"}`))
	}))
	defer server.Close()
	sender, err := NewFCMSender(context.Background(), "shop-proj", testServiceAccountJSON(t, server.URL+"/token"), WithFCMBaseURL(server.URL))
	if err != nil {
		t.Fatalf("NewFCMSender: %v", err)
	}
	if err := sender.Send(context.Background(), model.PushToken{Token: "fid-123", Kind: model.PushKindFID},
		model.PushMessage{Title: "Order shipped", Body: "Parcel is on the way"}); err != nil {
		t.Fatalf("Send: %v", err)
	}
	message := raw["message"]
	if message["fid"] != "fid-123" {
		t.Fatalf("fid = %v, want fid-123 (message %v)", message["fid"], message)
	}
	if _, ok := message["token"]; ok {
		t.Fatalf("an installation ID must not be sent as token: %v", message)
	}
}

func TestFCMSenderStopsCallingAFailingFCM(t *testing.T) {
	var sends atomic.Int64
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.URL.Path == "/token" {
			w.Header().Set("Content-Type", "application/json")
			_, _ = w.Write([]byte(`{"access_token":"fake-token","token_type":"Bearer","expires_in":3600}`))
			return
		}
		sends.Add(1)
		w.Header().Set("Content-Type", "application/json")
		w.WriteHeader(http.StatusServiceUnavailable)
		_, _ = w.Write([]byte(`{"error":{"status":"UNAVAILABLE","message":"backend down"}}`))
	}))
	defer server.Close()
	sender, err := NewFCMSender(context.Background(), "shop-proj", testServiceAccountJSON(t, server.URL+"/token"), WithFCMBaseURL(server.URL))
	if err != nil {
		t.Fatal(err)
	}
	if sender.client.Timeout != fcmTimeout {
		t.Fatalf("client timeout %v, want %v", sender.client.Timeout, fcmTimeout)
	}
	device := model.PushToken{Token: "token-1"}
	for range fcmBreakerThreshold {
		if err := sender.Send(context.Background(), device, model.PushMessage{Title: "t"}); err == nil {
			t.Fatal("a 503 was reported as delivered")
		}
	}
	err = sender.Send(context.Background(), device, model.PushMessage{Title: "t"})
	if !errors.Is(err, resilience.ErrOpen) {
		t.Fatalf("after %d failures: %v, want the circuit open", fcmBreakerThreshold, err)
	}
	if got := sends.Load(); got != fcmBreakerThreshold {
		t.Fatalf("%d sends reached FCM, want %d: an open circuit must not call it", got, fcmBreakerThreshold)
	}
}

func TestFCMRejectedTokensDoNotOpenTheCircuit(t *testing.T) {
	if fcmFailure(fmt.Errorf("fcm: UNREGISTERED: %w", domain.ErrPushTokenRejected)) {
		t.Fatal("a rejected token counted as FCM failing")
	}
	if fcmFailure(&fcmStatusError{status: http.StatusBadRequest}) {
		t.Fatal("a 400 counted as FCM failing")
	}
	if !fcmFailure(&fcmStatusError{status: http.StatusTooManyRequests}) || !fcmFailure(errors.New("dial tcp: refused")) {
		t.Fatal("rate limiting and network errors must count")
	}
}
