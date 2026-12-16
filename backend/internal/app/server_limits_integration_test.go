//go:build integration

package app_test

import (
	"bufio"
	"bytes"
	"context"
	"image"
	"image/color"
	"image/png"
	"math/rand/v2"
	"net/http"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
)

// The chat event stream lives up to five minutes, far past the server's
// write timeout for ordinary responses: it must lift the deadline for its
// own connection, or every chat would drop when the timeout passes.
func TestChatEventStreamOutlivesTheWriteTimeout(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.HTTPWriteTimeout = time.Second
	})
	seller := login(t, server, testSellerEmail, testPassword)
	const email = "chat.deadline@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)
	started := server.request(t, http.MethodPost, "/api/v1/conversations", customer.Token, "", map[string]any{
		"seller_id": seller.User.ID.Hex(), "body": "Do you ship to Chiang Mai?",
	})
	requireSuccess(t, started, http.StatusCreated)
	var opened struct {
		Conversation model.Conversation `json:"conversation"`
	}
	decodeJSON(t, started.Data, &opened)
	path := "/api/v1/conversations/" + opened.Conversation.ID.Hex()

	ctx, cancel := context.WithCancel(t.Context())
	defer cancel()
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, server.url+path+"/events", nil)
	if err != nil {
		t.Fatal(err)
	}
	req.Header.Set("Authorization", "Bearer "+customer.Token)
	resp, err := (&http.Client{}).Do(req) // no client timeout: the stream is long-lived
	if err != nil {
		t.Fatal(err)
	}
	defer func() { _ = resp.Body.Close() }()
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

	// Past the 1 s write timeout, the seller replies; the event must arrive.
	time.Sleep(1500 * time.Millisecond)
	reply := server.request(t, http.MethodPost, path+"/messages",
		seller.Token, "", map[string]any{"body": "Yes, two days."})
	requireSuccess(t, reply, http.StatusCreated)
	deadline := time.After(5 * time.Second)
	for {
		select {
		case line, ok := <-lines:
			if !ok {
				t.Fatal("the stream closed: the write timeout cut it off")
			}
			if line == "event: changed" {
				return
			}
		case <-deadline:
			t.Fatal("no changed event after the write timeout passed")
		}
	}
}

// The general body limit must not reach the image uploads, which accept
// files of up to model.MaxImageUploadBytes.
func TestImageUploadsAreExemptFromTheBodyLimit(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.RequestBodyLimit = 1 << 20
	})
	customer := login(t, server, testCustomerEmail, testPassword)

	// Random pixels do not compress: well over 1 MB as a PNG.
	noise := image.NewRGBA(image.Rect(0, 0, 700, 700))
	for x := range 700 {
		for y := range 700 {
			noise.Set(x, y, color.RGBA{uint8(rand.IntN(256)), uint8(rand.IntN(256)), uint8(rand.IntN(256)), 255})
		}
	}
	var file bytes.Buffer
	if err := png.Encode(&file, noise); err != nil {
		t.Fatal(err)
	}
	if file.Len() <= 1<<20 {
		t.Fatalf("test image is only %d bytes", file.Len())
	}
	uploaded := server.upload(t, "/api/v1/users/me/profile-image", customer.Token, file.Bytes())
	requireSuccess(t, uploaded, http.StatusCreated)

	// An ordinary JSON body over the limit is refused.
	huge := strings.Repeat("x", 1<<20)
	refused := server.request(t, http.MethodPut, "/api/v1/users/me", customer.Token, "", map[string]any{"name": huge})
	requireError(t, refused, http.StatusRequestEntityTooLarge, "payload_too_large")
}
