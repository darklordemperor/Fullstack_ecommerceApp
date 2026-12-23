//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"

	"ecommerce/backend/internal/domain/model"
)

func TestOrderEmailsFollowTheOrder(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	const email = "order-mail@example.com"
	customerID := registerCustomer(t, server, email).ID
	customer := login(t, server, email, testPassword)
	if _, err := server.database.Collection("users").UpdateOne(t.Context(),
		bson.M{"_id": customerID}, bson.M{"$set": bson.M{"email_verified": true}}); err != nil {
		t.Fatal(err)
	}
	product := createProduct(t, server, seller.Token, validProduct("Mailed Lamp", 150))
	stop := runWorkers(t, server)
	defer stop()

	server.language = "th-TH"
	response := server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token,
		"integration-order-email-0001", map[string]any{"product_id": product.ID.Hex(), "quantity": 1})
	server.language = ""
	requireSuccess(t, response, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, response.Data, &checkout)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
		map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
	waitForEmail(t, server, email, "ยืนยันการชำระเงินแล้ว", "Mailed Lamp")

	// An app from before order emails leaves the switch alone; a newer one
	// turns it off.
	preferences := func(body map[string]any) model.NotificationPreferences {
		t.Helper()
		for _, category := range []string{"orders", "stock_alerts", "questions", "shops"} {
			body[category] = true
		}
		saved := server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", customer.Token, "", body)
		requireSuccess(t, saved, http.StatusOK)
		var prefs model.NotificationPreferences
		decodeJSON(t, saved.Data, &prefs)
		return prefs
	}
	if prefs := preferences(map[string]any{}); !prefs.OrderEmails || !prefs.WishlistDeals {
		t.Fatalf("older app's save = %+v", prefs)
	}

	fulfil := func(body map[string]any) {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodPut,
			"/api/v1/seller/orders/"+checkout.OrderIDs[0]+"/fulfillment", seller.Token, "", body), http.StatusOK)
	}
	fulfil(map[string]any{"status": model.OrderStatusProcessing})
	fulfil(map[string]any{"status": model.OrderStatusShipped, "tracking_carrier": "Integration Express", "tracking_number": "MAIL-1"})
	waitForEmail(t, server, email, "คำสั่งซื้อของคุณกำลังจัดส่ง", "Integration Express MAIL-1")

	if prefs := preferences(map[string]any{"order_emails": false}); prefs.OrderEmails {
		t.Fatal("order emails stayed on")
	}
	fulfil(map[string]any{"status": model.OrderStatusDelivered})
	deadline := time.Now().Add(8 * time.Second)
	for {
		count, err := server.database.Collection("notifications").CountDocuments(t.Context(), bson.M{
			"user_id": customerID, "data.status": model.OrderStatusDelivered, "email_state": model.PushStateSkipped,
		})
		if err == nil && count == 1 {
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf("the delivered email was not skipped: %d, %v", count, err)
		}
		time.Sleep(50 * time.Millisecond)
	}
	if sent := server.emails.count(email); sent != 2 {
		t.Fatalf("%d emails, want 2 (none for processing or delivered)", sent)
	}
}

func waitForEmail(t *testing.T, server *integrationServer, to, subject, text string) {
	t.Helper()
	deadline := time.Now().Add(8 * time.Second)
	for {
		server.emails.mu.Lock()
		for _, message := range server.emails.sent {
			if message.To == to && message.Subject == subject && strings.Contains(message.Text, text) {
				server.emails.mu.Unlock()
				return
			}
		}
		sent := len(server.emails.sent)
		server.emails.mu.Unlock()
		if time.Now().After(deadline) {
			t.Fatalf("no email %q with %q to %s (%d sent)", subject, text, to, sent)
		}
		time.Sleep(50 * time.Millisecond)
	}
}
