//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestCustomerConfirmsThatAnOrderArrived(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	_, order := createPaidOrder(t, server, seller, customer, "Received lamp")
	path := "/api/v1/orders/" + order.ID.Hex() + "/received"
	confirm := func(token string) apiResponse {
		return server.request(t, http.MethodPost, path, token, "", nil)
	}
	requireError(t, confirm(customer.Token), http.StatusConflict, "order_not_shipped")
	for _, step := range []map[string]any{
		{"status": model.OrderStatusProcessing},
		{"status": model.OrderStatusShipped, "tracking_carrier": "Thailand Post", "tracking_number": "TH1"},
	} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+order.ID.Hex()+"/fulfillment",
			seller.Token, "", step), http.StatusOK)
	}
	requireError(t, confirm(seller.Token), http.StatusNotFound, "not_found")

	// Sent twice, as after a lost answer.
	for range 2 {
		confirmed := confirm(customer.Token)
		requireSuccess(t, confirmed, http.StatusOK)
		var now model.Order
		decodeJSON(t, confirmed.Data, &now)
		if now.Status != model.OrderStatusDelivered || now.DeliveredAt == nil || now.TrackingNumber != "TH1" {
			t.Fatalf("order = %+v", now)
		}
	}
	sales, err := server.database.Collection("seller_ledger").CountDocuments(t.Context(),
		bson.M{"order_id": order.ID, "kind": model.LedgerKindSale})
	if err != nil || sales != 1 {
		t.Fatalf("sales booked = %d, %v; want 1", sales, err)
	}
	due, err := server.database.Collection("orders").CountDocuments(t.Context(),
		bson.M{"_id": order.ID, "points_due_at": bson.M{"$exists": true}, "review_reminder": model.ReviewReminderWaiting})
	if err != nil || due != 1 {
		t.Fatalf("points and the review reminder should be waiting: %d, %v", due, err)
	}
	told, err := server.database.Collection("notifications").CountDocuments(t.Context(),
		bson.M{"user_id": seller.User.ID, "type": model.NotificationTypeOrderReceived})
	if err != nil || told != 1 {
		t.Fatalf("the shop was told %d times, %v; want once", told, err)
	}
}
