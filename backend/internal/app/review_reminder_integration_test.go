//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
)

func TestReviewRemindersFollowADelivery(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) { cfg.ReviewReminderDelay = 0 })
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	reviewed := createProduct(t, server, seller.Token, validProduct("Reviewed Mug", 90))
	waiting := createProduct(t, server, seller.Token, validProduct("Waiting Lamp", 90))
	reviewedOrder := deliverProduct(t, server, seller, customer, reviewed, "reminder-reviewed")
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+reviewed.ID.Hex()+"/reviews", customer.Token, "",
		map[string]any{"rating": 5, "title": "A good mug", "body": "It keeps the coffee warm"}), http.StatusOK)
	waitingOrder := deliverProduct(t, server, seller, customer, waiting, "reminder-waiting")

	stop := runWorkers(t, server)
	defer stop()
	orders := server.database.Collection("orders")
	decided := func(id model.ID) {
		t.Helper()
		for deadline := time.Now().Add(8 * time.Second); ; time.Sleep(100 * time.Millisecond) {
			left, err := orders.CountDocuments(t.Context(), bson.M{"_id": id, "review_reminder": bson.M{"$exists": true}})
			if err != nil {
				t.Fatal(err)
			}
			if left == 0 {
				return
			}
			if time.Now().After(deadline) {
				t.Fatalf("order %s is still waiting", id.Hex())
			}
		}
	}
	decided(reviewedOrder)
	decided(waitingOrder)
	cursor, err := server.database.Collection("notifications").Find(t.Context(),
		bson.M{"type": model.NotificationTypeReviewReminder})
	if err != nil {
		t.Fatal(err)
	}
	var sent []model.AppNotification
	if err := cursor.All(t.Context(), &sent); err != nil {
		t.Fatal(err)
	}
	if len(sent) != 1 || sent[0].Data["order_id"] != waitingOrder.Hex() || sent[0].Data["product_id"] != waiting.ID.Hex() {
		t.Fatalf("reminders = %+v", sent)
	}
}
