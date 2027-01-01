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

// TestCartRemindersComeOncePerChange leaves a cart alone, changes it and
// empties it.
func TestCartRemindersComeOncePerChange(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) { cfg.CartReminderDelay = time.Second })
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("Forgotten lamp", 90))
	mug := createProduct(t, server, seller.Token, validProduct("Forgotten mug", 90))
	defer runWorkers(t, server)()

	add := func(product model.Product) {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
			map[string]any{"product_id": product.ID.Hex(), "quantity": 1}), http.StatusOK)
	}
	reminders := func() []model.AppNotification {
		t.Helper()
		cursor, err := server.database.Collection("notifications").Find(t.Context(),
			bson.M{"type": model.NotificationTypeCartReminder})
		if err != nil {
			t.Fatal(err)
		}
		var sent []model.AppNotification
		if err := cursor.All(t.Context(), &sent); err != nil {
			t.Fatal(err)
		}
		return sent
	}
	waitUntilDecided := func() {
		t.Helper()
		for deadline := time.Now().Add(10 * time.Second); ; time.Sleep(100 * time.Millisecond) {
			waiting, err := server.database.Collection("carts").CountDocuments(t.Context(),
				bson.M{"reminder": model.CartReminderWaiting})
			if err != nil {
				t.Fatal(err)
			}
			if waiting == 0 {
				return
			}
			if time.Now().After(deadline) {
				t.Fatal("the cart is still waiting")
			}
		}
	}

	add(lamp)
	waitUntilDecided()
	if sent := reminders(); len(sent) != 1 || sent[0].Data["product_name"] != "Forgotten lamp" || sent[0].Data["more"] != "0" {
		t.Fatalf("first reminder = %+v", sent)
	}
	// Reading the cart is no change: nothing waits again.
	requireSuccess(t, server.request(t, http.MethodGet, "/api/v1/cart", customer.Token, "", nil), http.StatusOK)
	waitUntilDecided()

	// The switch is optional for older apps, and off means no notification.
	preferences := map[string]any{"orders": true, "stock_alerts": true, "questions": true, "shops": true, "cart_reminders": false}
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", customer.Token, "", preferences), http.StatusOK)
	delete(preferences, "cart_reminders")
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", customer.Token, "", preferences), http.StatusOK)
	add(mug)
	waitUntilDecided()
	if sent := reminders(); len(sent) != 1 {
		t.Fatalf("reminded although switched off: %+v", sent)
	}

	preferences["cart_reminders"] = true
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", customer.Token, "", preferences), http.StatusOK)
	add(mug)
	waitUntilDecided()
	if sent := reminders(); len(sent) != 2 {
		t.Fatalf("a changed cart must be reminded about once more: %+v", sent)
	}
}
