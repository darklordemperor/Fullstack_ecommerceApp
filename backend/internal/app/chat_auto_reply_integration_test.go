//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestShopAnswersWhileAway covers when the automatic answer is sent, that it
// comes once, and that the customer's message still waits for a person.
func TestShopAnswersWhileAway(t *testing.T) {
	const path = "/api/v1/seller/chat-auto-reply"
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	settings := func(response apiResponse) model.ChatAutoReply {
		t.Helper()
		requireSuccess(t, response, http.StatusOK)
		var reply model.ChatAutoReply
		decodeJSON(t, response.Data, &reply)
		return reply
	}
	if got := settings(server.request(t, http.MethodGet, path, seller.Token, "", nil)); got != model.DefaultChatAutoReply() {
		t.Fatalf("a new shop's answer = %+v", got)
	}
	want := model.ChatAutoReply{Enabled: true, Text: "ร้านปิดแล้ว We answer tomorrow.", Opens: "00:00", Closes: "23:59"}
	for _, bad := range []model.ChatAutoReply{
		{Enabled: true, Text: " ", Opens: "09:00", Closes: "18:00"},
		{Enabled: true, Text: "Hi", Opens: "18:00", Closes: "09:00"},
	} {
		requireError(t, server.request(t, http.MethodPut, path, seller.Token, "", bad), http.StatusBadRequest, "validation_error")
	}
	requireError(t, server.request(t, http.MethodPut, path, customer.Token, "", want), http.StatusForbidden, "forbidden")
	if got := settings(server.request(t, http.MethodPut, path, seller.Token, "", want)); got != want {
		t.Fatalf("saved = %+v", got)
	}

	write := func(body string) model.ID {
		t.Helper()
		response := server.request(t, http.MethodPost, "/api/v1/conversations", customer.Token, "",
			map[string]any{"seller_id": seller.User.ID.Hex(), "body": body})
		requireSuccess(t, response, http.StatusCreated)
		var opened struct {
			Conversation model.Conversation `json:"conversation"`
		}
		decodeJSON(t, response.Data, &opened)
		return opened.Conversation.ID
	}
	var chat model.ID
	automatic := func() int {
		t.Helper()
		count, err := server.database.Collection("chat_messages").CountDocuments(t.Context(),
			bson.M{"conversation_id": chat, "automatic": true, "sender_side": model.ChatSideSeller, "body": want.Text})
		if err != nil {
			t.Fatal(err)
		}
		return int(count)
	}
	if chat = write("Anyone there?"); automatic() != 0 {
		t.Fatal("an open shop answered by itself")
	}

	// Closed today and tomorrow, in case the test runs over midnight.
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/profile", seller.Token, "", map[string]any{
		"closed_dates": []string{model.BangkokDay(time.Now()), model.BangkokDay(time.Now().AddDate(0, 0, 1))},
	}), http.StatusOK)
	write("Is the lamp white?")
	write("Or black?")
	if got := automatic(); got != 1 {
		t.Fatalf("%d automatic answers, want 1", got)
	}
	inbox := server.request(t, http.MethodGet, "/api/v1/seller/conversations", seller.Token, "", nil)
	requireSuccess(t, inbox, http.StatusOK)
	var listed []model.Conversation
	decodeJSON(t, inbox.Data, &listed)
	if len(listed) != 1 || listed[0].LastMessage != "Or black?" || listed[0].SellerUnread != 3 ||
		listed[0].LastSenderSide != model.ChatSideCustomer || listed[0].CustomerUnread != 0 {
		t.Fatalf("the shop's inbox = %+v", listed)
	}

	// Half a day later it may answer again; the shop's own messages never do.
	if _, err := server.database.Collection("conversations").UpdateOne(t.Context(), bson.M{"_id": chat},
		bson.M{"$set": bson.M{"auto_replied_at": time.Now().Add(-model.ChatAutoReplyPause - time.Minute)}}); err != nil {
		t.Fatal(err)
	}
	messages := "/api/v1/conversations/" + chat.Hex() + "/messages"
	requireSuccess(t, server.request(t, http.MethodPost, messages, seller.Token, "",
		map[string]any{"body": "White."}), http.StatusCreated)
	if got := automatic(); got != 1 {
		t.Fatalf("the shop answered itself: %d", got)
	}
	write("Thanks!")
	if got := automatic(); got != 2 {
		t.Fatalf("%d automatic answers, want 2", got)
	}

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", seller.Token, "", nil)
	requireSuccess(t, export, http.StatusOK)
	var data model.PersonalDataExport
	decodeJSON(t, export.Data, &data)
	if data.ChatAutoReply == nil || *data.ChatAutoReply != want {
		t.Errorf("export = %+v", data.ChatAutoReply)
	}
}
