//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestChatBlockingAndMessageReports covers a participant blocking a chat
// (nobody writes until the same side unblocks it), reporting the other
// side's message, and an admin removing it from the report queue.
func TestChatBlockingAndMessageReports(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	outsider := login(t, server, testCustomerEmail, testPassword)
	const email = "chat.reporter@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	started := server.request(t, http.MethodPost, "/api/v1/conversations", customer.Token, "", map[string]any{
		"seller_id": seller.User.ID.Hex(), "body": "Hello, is the lamp in stock?",
	})
	requireSuccess(t, started, http.StatusCreated)
	var opened struct {
		Conversation model.Conversation `json:"conversation"`
		Message      model.ChatMessage  `json:"message"`
	}
	decodeJSON(t, started.Data, &opened)
	conversationPath := "/api/v1/conversations/" + opened.Conversation.ID.Hex()
	send := func(token, body string) apiResponse {
		return server.request(t, http.MethodPost, conversationPath+"/messages", token, "", map[string]any{"body": body})
	}
	reply := send(seller.Token, "Buy now at my other shop: call 080-000-0000")
	requireSuccess(t, reply, http.StatusCreated)
	var spam model.ChatMessage
	decodeJSON(t, reply.Data, &spam)

	// The customer blocks: neither side can write, starting again is refused
	// too, the shop cannot lift it, and an outsider cannot touch it.
	requireError(t, server.request(t, http.MethodPut, conversationPath+"/block", outsider.Token, "", nil),
		http.StatusNotFound, "not_found")
	blocked := server.request(t, http.MethodPut, conversationPath+"/block", customer.Token, "", nil)
	requireSuccess(t, blocked, http.StatusOK)
	var state model.Conversation
	decodeJSON(t, blocked.Data, &state)
	if state.BlockedBy != model.ChatSideCustomer {
		t.Fatalf("blocked_by = %q, want customer", state.BlockedBy)
	}
	shopView := server.request(t, http.MethodGet, conversationPath+"/messages", seller.Token, "", nil)
	requireSuccess(t, shopView, http.StatusOK)
	var blockedPage model.ChatMessagePage
	decodeJSON(t, shopView.Data, &blockedPage)
	if blockedPage.BlockedBy != model.ChatSideCustomer {
		t.Fatalf("messages page blocked_by = %q, want customer", blockedPage.BlockedBy)
	}
	requireError(t, send(seller.Token, "Hello?"), http.StatusForbidden, "chat_blocked")
	requireError(t, send(customer.Token, "Still there?"), http.StatusForbidden, "chat_blocked")
	requireError(t, server.request(t, http.MethodPost, "/api/v1/conversations", customer.Token, "", map[string]any{
		"seller_id": seller.User.ID.Hex(), "body": "Starting over",
	}), http.StatusForbidden, "chat_blocked")
	requireError(t, server.request(t, http.MethodDelete, conversationPath+"/block", seller.Token, "", nil),
		http.StatusForbidden, "chat_blocked")
	// Blocking twice changes nothing.
	requireSuccess(t, server.request(t, http.MethodPut, conversationPath+"/block", seller.Token, "", nil), http.StatusOK)
	messages, err := server.database.Collection("chat_messages").CountDocuments(t.Context(),
		bson.M{"conversation_id": opened.Conversation.ID})
	if err != nil {
		t.Fatal(err)
	}
	if messages != 2 {
		t.Fatalf("messages after blocked sends = %d, want 2", messages)
	}
	unblocked := server.request(t, http.MethodDelete, conversationPath+"/block", customer.Token, "", nil)
	requireSuccess(t, unblocked, http.StatusOK)
	var after model.Conversation
	decodeJSON(t, unblocked.Data, &after)
	if after.BlockedBy != "" {
		t.Fatalf("blocked_by after unblock = %q", after.BlockedBy)
	}
	requireSuccess(t, send(customer.Token, "Please keep to this shop."), http.StatusCreated)

	// Reports: only the other participant, once; never one's own message.
	report := func(token, messageID string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/reports", token, "", map[string]any{
			"target_type": "chat_message", "target_id": messageID, "reason": "spam",
		})
	}
	requireError(t, report(outsider.Token, spam.ID.Hex()), http.StatusNotFound, "not_found")
	requireError(t, report(seller.Token, spam.ID.Hex()), http.StatusForbidden, "own_content")
	requireSuccess(t, report(customer.Token, spam.ID.Hex()), http.StatusCreated)
	requireError(t, report(customer.Token, spam.ID.Hex()), http.StatusConflict, "already_reported")

	// The queue shows that message only, with its author and conversation.
	queue := server.request(t, http.MethodGet, "/api/v1/admin/reports?type=chat_message", admin.Token, "", nil)
	requireSuccess(t, queue, http.StatusOK)
	var rows []model.ReportedContent
	decodeJSON(t, queue.Data, &rows)
	if len(rows) != 1 || rows[0].TargetID != spam.ID || rows[0].Text != spam.Body ||
		rows[0].ConversationID != opened.Conversation.ID || rows[0].AuthorName == "" || rows[0].ContentMissing {
		t.Fatalf("chat report queue = %+v", rows)
	}

	// Removal empties the message, closes the report and tells the shop.
	requireError(t, server.request(t, http.MethodDelete, "/api/v1/admin/chat-messages/"+spam.ID.Hex()+"?reason=bogus",
		admin.Token, "", nil), http.StatusBadRequest, "invalid_report")
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/admin/chat-messages/"+spam.ID.Hex()+"?reason=spam",
		admin.Token, "", nil), http.StatusOK)
	requireError(t, server.request(t, http.MethodDelete, "/api/v1/admin/chat-messages/"+spam.ID.Hex(),
		admin.Token, "", nil), http.StatusNotFound, "not_found")
	read := server.request(t, http.MethodGet, conversationPath+"/messages", customer.Token, "", nil)
	requireSuccess(t, read, http.StatusOK)
	var page model.ChatMessagePage
	decodeJSON(t, read.Data, &page)
	var removed *model.ChatMessage
	for i := range page.Items {
		if page.Items[i].ID == spam.ID {
			removed = &page.Items[i]
		}
	}
	if removed == nil || !removed.Removed || removed.Body != "" {
		t.Fatalf("removed message = %+v", removed)
	}
	open := server.request(t, http.MethodGet, "/api/v1/admin/reports?type=chat_message", admin.Token, "", nil)
	requireSuccess(t, open, http.StatusOK)
	decodeJSON(t, open.Data, &rows)
	if len(rows) != 0 {
		t.Fatalf("open chat reports after removal = %+v", rows)
	}
	var notice struct {
		Type string            `bson:"type"`
		Data map[string]string `bson:"data"`
	}
	if err := server.database.Collection("notifications").FindOne(t.Context(), bson.M{
		"user_id": seller.User.ID, "type": model.NotificationTypeContentRemoved,
	}).Decode(&notice); err != nil {
		t.Fatalf("content_removed notification: %v", err)
	}
	if notice.Data["removed"] != model.RemovedChatMessage || notice.Data["side"] != model.ChatSideSeller ||
		notice.Data["conversation_id"] != opened.Conversation.ID.Hex() {
		t.Fatalf("notification data = %+v", notice.Data)
	}
	if got := auditActions(t, server, admin.Token)["chat_message.removed"]; got != 1 {
		t.Fatalf("chat_message.removed audit entries = %d, want 1", got)
	}
}
