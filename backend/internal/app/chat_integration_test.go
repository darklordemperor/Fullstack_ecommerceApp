//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestCustomerAndShopChat(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	const email = "chat.customer@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)
	outsider := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Chat Lamp", 120))

	// Refusals: empty message, own shop, unknown shop, another shop's product.
	start := func(token string, body map[string]any) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/conversations", token, "", body)
	}
	requireError(t, start(customer.Token, map[string]any{"seller_id": seller.User.ID.Hex(), "body": "   "}),
		http.StatusBadRequest, "invalid_chat_message")
	requireError(t, start(customer.Token, map[string]any{"seller_id": seller.User.ID.Hex(), "body": strings.Repeat("ก", 1001)}),
		http.StatusBadRequest, "invalid_chat_message")
	requireError(t, start(seller.Token, map[string]any{"seller_id": seller.User.ID.Hex(), "body": "hello"}),
		http.StatusForbidden, "own_shop_chat")
	requireError(t, start(customer.Token, map[string]any{"seller_id": outsider.User.ID.Hex(), "body": "hello"}),
		http.StatusNotFound, "not_found")

	// The customer writes twice about a product: one conversation, one
	// notification for the unread burst.
	started := start(customer.Token, map[string]any{
		"seller_id": seller.User.ID.Hex(), "product_id": product.ID.Hex(),
		"body": "สวัสดีครับ does this lamp come in white?",
	})
	requireSuccess(t, started, http.StatusCreated)
	var opened struct {
		Conversation model.Conversation `json:"conversation"`
		Message      model.ChatMessage  `json:"message"`
	}
	decodeJSON(t, started.Data, &opened)
	conversation := opened.Conversation
	if opened.Message.ProductID == nil || *opened.Message.ProductID != product.ID ||
		opened.Message.SenderSide != model.ChatSideCustomer {
		t.Fatalf("first message = %+v", opened.Message)
	}
	again := start(customer.Token, map[string]any{"seller_id": seller.User.ID.Hex(), "body": "And is it dimmable?"})
	requireSuccess(t, again, http.StatusCreated)
	var reopened struct {
		Conversation model.Conversation `json:"conversation"`
	}
	decodeJSON(t, again.Data, &reopened)
	if reopened.Conversation.ID != conversation.ID {
		t.Fatalf("a second start must reuse the conversation: %s vs %s", reopened.Conversation.ID, conversation.ID)
	}
	notifications := func(userID model.ID) int64 {
		t.Helper()
		count, err := server.database.Collection("notifications").CountDocuments(t.Context(),
			bson.M{"user_id": userID, "type": model.NotificationTypeChatMessage})
		if err != nil {
			t.Fatal(err)
		}
		return count
	}
	if got := notifications(seller.User.ID); got != 1 {
		t.Fatalf("seller chat notifications = %d, want 1 for the unread burst", got)
	}

	// The shop sees it unread, reads it, and replies.
	unread := func(path, token string) int {
		t.Helper()
		response := server.request(t, http.MethodGet, path, token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var body struct {
			Unread int `json:"unread"`
		}
		decodeJSON(t, response.Data, &body)
		return body.Unread
	}
	if got := unread("/api/v1/seller/conversations/unread", seller.Token); got != 2 {
		t.Fatalf("seller unread = %d, want 2", got)
	}
	inbox := server.request(t, http.MethodGet, "/api/v1/seller/conversations", seller.Token, "", nil)
	requireSuccess(t, inbox, http.StatusOK)
	var listed []model.Conversation
	decodeJSON(t, inbox.Data, &listed)
	if len(listed) != 1 || listed[0].CustomerName != "Other Customer" || listed[0].LastMessage != "And is it dimmable?" {
		t.Fatalf("seller inbox = %+v", listed)
	}
	messagesPath := "/api/v1/conversations/" + conversation.ID.Hex() + "/messages"
	read := server.request(t, http.MethodGet, messagesPath, seller.Token, "", nil)
	requireSuccess(t, read, http.StatusOK)
	var page model.ChatMessagePage
	decodeJSON(t, read.Data, &page)
	if len(page.Items) != 2 || page.HasBefore || page.Items[0].Body != opened.Message.Body {
		t.Fatalf("messages = %+v", page)
	}
	if got := unread("/api/v1/seller/conversations/unread", seller.Token); got != 0 {
		t.Fatalf("reading must clear the seller's unread count, got %d", got)
	}
	requireSuccess(t, server.request(t, http.MethodPost, messagesPath, seller.Token, "", map[string]any{
		"body": "Yes, white and black, and it works with dimmers.",
	}), http.StatusCreated)
	if got := unread("/api/v1/conversations/unread", customer.Token); got != 1 {
		t.Fatalf("customer unread = %d, want 1", got)
	}
	if got := notifications(customer.User.ID); got != 1 {
		t.Fatalf("customer chat notifications = %d, want 1", got)
	}

	// Older pages and privacy: a third party cannot read or write.
	older := server.request(t, http.MethodGet, messagesPath+"?limit=1&before="+page.Items[1].ID.Hex(), customer.Token, "", nil)
	requireSuccess(t, older, http.StatusOK)
	decodeJSON(t, older.Data, &page)
	if len(page.Items) != 1 || page.Items[0].ID != opened.Message.ID || page.HasBefore {
		t.Fatalf("older page = %+v", page)
	}
	requireError(t, server.request(t, http.MethodGet, messagesPath, outsider.Token, "", nil), http.StatusNotFound, "not_found")
	requireError(t, server.request(t, http.MethodPost, messagesPath, outsider.Token, "", map[string]any{"body": "hi"}),
		http.StatusNotFound, "not_found")

	// The export carries the chat; deleting the account removes it.
	exported := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
	requireSuccess(t, exported, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, exported.Data, &export)
	if export.FormatVersion != model.DataExportFormatVersion || len(export.Conversations) != 1 || len(export.ChatMessages) != 3 {
		t.Fatalf("export chats = %d conversations, %d messages (format %d)",
			len(export.Conversations), len(export.ChatMessages), export.FormatVersion)
	}
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	for collection, filter := range map[string]bson.M{
		"conversations": {"_id": conversation.ID},
		"chat_messages": {"conversation_id": conversation.ID},
	} {
		count, err := server.database.Collection(collection).CountDocuments(t.Context(), filter)
		if err != nil || count != 0 {
			t.Fatalf("%s left after erasure: %d, %v", collection, count, err)
		}
	}
}
