//go:build integration

package app_test

import (
	"bufio"
	"context"
	"net/http"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

// TestChatEventStream opens a participant's event stream and checks a reply
// from the other side arrives as a "changed" event; outsiders get 404.
func TestChatEventStream(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	outsider := login(t, server, testCustomerEmail, testPassword)
	const email = "chat.events@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	started := server.request(t, http.MethodPost, "/api/v1/conversations", customer.Token, "", map[string]any{
		"seller_id": seller.User.ID.Hex(), "body": "Is the lamp warm white?",
	})
	requireSuccess(t, started, http.StatusCreated)
	var opened struct {
		Conversation model.Conversation `json:"conversation"`
	}
	decodeJSON(t, started.Data, &opened)
	path := "/api/v1/conversations/" + opened.Conversation.ID.Hex()

	stream := func(token string) (*http.Response, context.CancelFunc) {
		t.Helper()
		ctx, cancel := context.WithCancel(t.Context())
		req, err := http.NewRequestWithContext(ctx, http.MethodGet, server.url+path+"/events", nil)
		if err != nil {
			t.Fatal(err)
		}
		req.Header.Set("Authorization", "Bearer "+token)
		resp, err := server.client.Do(req)
		if err != nil {
			t.Fatal(err)
		}
		return resp, cancel
	}

	denied, cancelDenied := stream(outsider.Token)
	if denied.StatusCode != http.StatusNotFound {
		t.Fatalf("outsider stream status = %d, want 404", denied.StatusCode)
	}
	_ = denied.Body.Close()
	cancelDenied()

	resp, cancel := stream(customer.Token)
	defer cancel()
	defer func() { _ = resp.Body.Close() }()
	if resp.StatusCode != http.StatusOK || !strings.HasPrefix(resp.Header.Get("Content-Type"), "text/event-stream") {
		t.Fatalf("stream status %d, content type %q", resp.StatusCode, resp.Header.Get("Content-Type"))
	}
	lines := make(chan string, 16)
	go func() {
		defer close(lines)
		reader := bufio.NewReader(resp.Body)
		for {
			line, err := reader.ReadString('\n')
			if err != nil {
				return
			}
			lines <- strings.TrimSpace(line)
		}
	}()
	waitFor := func(want string) {
		t.Helper()
		deadline := time.After(5 * time.Second)
		for {
			select {
			case line, open := <-lines:
				if !open {
					t.Fatalf("stream ended before %q", want)
				}
				if line == want {
					return
				}
			case <-deadline:
				t.Fatalf("no %q within 5 s", want)
			}
		}
	}
	waitFor(": connected")

	requireSuccess(t, server.request(t, http.MethodPost, path+"/messages", seller.Token, "", map[string]any{
		"body": "Yes, warm white.",
	}), http.StatusCreated)
	waitFor("event: changed")

	// A block is a change too: the open chat shows it without polling.
	requireSuccess(t, server.request(t, http.MethodPut, path+"/block", seller.Token, "", nil), http.StatusOK)
	waitFor("event: changed")
}
