//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// Photos in a chat: both sides send them, nobody else can, a block stops
// them, an admin sees a reported one, and the files go with the message or
// the account.
func TestChatPhotosFromUploadToErasure(t *testing.T) {
	server, store, s3Config := newS3IntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	outsider := login(t, server, testCustomerEmail, testPassword)
	const email = "chat.photographer@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	started := server.request(t, http.MethodPost, "/api/v1/conversations", customer.Token, "", map[string]any{
		"seller_id": seller.User.ID.Hex(), "body": "My lamp arrived broken.",
	})
	requireSuccess(t, started, http.StatusCreated)
	var opened struct {
		Conversation model.Conversation `json:"conversation"`
	}
	decodeJSON(t, started.Data, &opened)
	path := "/api/v1/conversations/" + opened.Conversation.ID.Hex()

	stored := func(url string) bool {
		t.Helper()
		_, _, err := store.Get(t.Context(), strings.TrimPrefix(url, s3Config.PublicBaseURL+"/"))
		return err == nil
	}
	send := func(token string) model.ChatMessage {
		t.Helper()
		response := server.upload(t, path+"/photos", token, testPNG(t, 640, 480))
		requireSuccess(t, response, http.StatusCreated)
		var message model.ChatMessage
		decodeJSON(t, response.Data, &message)
		if message.Photo == nil || !strings.HasPrefix(message.Photo.URL, s3Config.PublicBaseURL+"/images/chat/") {
			t.Fatalf("message = %+v, want a photo in the chat folder", message)
		}
		if !stored(message.Photo.URL) || !stored(message.Photo.ThumbnailURL) {
			t.Fatalf("photo files of %+v are missing", message.Photo)
		}
		return message
	}

	requireError(t, server.upload(t, path+"/photos", outsider.Token, testPNG(t, 640, 480)),
		http.StatusNotFound, "not_found")
	mine, theirs := send(customer.Token), send(seller.Token)
	if mine.Photo.URL == theirs.Photo.URL {
		t.Fatal("the same picture sent twice must not share a file")
	}

	inbox := server.request(t, http.MethodGet, "/api/v1/conversations", customer.Token, "", nil)
	requireSuccess(t, inbox, http.StatusOK)
	var conversations []model.Conversation
	decodeJSON(t, inbox.Data, &conversations)
	if len(conversations) != 1 || !conversations[0].LastPhoto || conversations[0].LastMessage != "" {
		t.Fatalf("inbox = %+v, want a photo as the last message", conversations)
	}

	requireSuccess(t, server.request(t, http.MethodPut, path+"/block", customer.Token, "", nil), http.StatusOK)
	requireError(t, server.upload(t, path+"/photos", seller.Token, testPNG(t, 640, 480)),
		http.StatusForbidden, "chat_blocked")
	requireSuccess(t, server.request(t, http.MethodDelete, path+"/block", customer.Token, "", nil), http.StatusOK)

	// The admin sees the reported photo; removing the message deletes it.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/reports", customer.Token, "", map[string]any{
		"target_type": "chat_message", "target_id": theirs.ID.Hex(), "reason": "offensive",
	}), http.StatusCreated)
	queue := server.request(t, http.MethodGet, "/api/v1/admin/reports?type=chat_message", admin.Token, "", nil)
	requireSuccess(t, queue, http.StatusOK)
	var rows []model.ReportedContent
	decodeJSON(t, queue.Data, &rows)
	if len(rows) != 1 || len(rows[0].Photos) != 1 || rows[0].Photos[0] != *theirs.Photo {
		t.Fatalf("queue = %+v, want the reported photo", rows)
	}
	requireSuccess(t, server.request(t, http.MethodDelete,
		"/api/v1/admin/chat-messages/"+theirs.ID.Hex()+"?reason=offensive", admin.Token, "", nil), http.StatusOK)
	if stored(theirs.Photo.URL) || stored(theirs.Photo.ThumbnailURL) {
		t.Fatal("the removed message's photo files are still stored")
	}
	read := server.request(t, http.MethodGet, path+"/messages", customer.Token, "", nil)
	requireSuccess(t, read, http.StatusOK)
	var page model.ChatMessagePage
	decodeJSON(t, read.Data, &page)
	last := page.Items[len(page.Items)-1]
	if last.ID != theirs.ID || !last.Removed || last.Photo != nil {
		t.Fatalf("removed message = %+v", last)
	}

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
	if export.status != http.StatusOK || !strings.Contains(string(export.body), mine.Photo.URL) {
		t.Fatalf("export lacks the chat photo: %d %s", export.status, export.body)
	}
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	if stored(mine.Photo.URL) || stored(mine.Photo.ThumbnailURL) {
		t.Fatal("the deleted account's chat photo files are still stored")
	}
}
