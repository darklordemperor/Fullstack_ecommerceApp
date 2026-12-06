//go:build integration

package app_test

import (
	"context"
	"encoding/json"
	"net/http"
	"sync"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func fastRestockSweeps(cfg *config.Config) {
	cfg.RestockAlertSweepInterval = 50 * time.Millisecond
	cfg.ReservationSweepInterval = 50 * time.Millisecond
}

func TestRestockAlertNotifiesWhenTheSellerRestocks(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastRestockSweeps)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	otherUser := registerCustomer(t, server, "restock.other@example.com")
	other := login(t, server, otherUser.Email, testPassword)

	draft := validProduct("Restock Serum", 690)
	draft["stock"] = 0
	serum := createProduct(t, server, seller.Token, draft)
	inStock := createProduct(t, server, seller.Token, validProduct("Restock Watch", 2590))
	alertPath := "/api/v1/products/" + serum.ID.Hex() + "/restock-alert"

	for _, session := range []sessionData{customer, other} {
		subscribed := server.request(t, http.MethodPut, alertPath, session.Token, "", nil)
		requireSuccess(t, subscribed, http.StatusOK)
		if !restockSubscribed(t, subscribed) {
			t.Fatalf("subscribe returned %s", subscribed.body)
		}
	}
	if !restockSubscribed(t, server.request(t, http.MethodGet, alertPath, customer.Token, "", nil)) {
		t.Fatal("status should report the subscription")
	}
	requireError(t,
		server.request(t, http.MethodPut, "/api/v1/products/"+inStock.ID.Hex()+"/restock-alert", customer.Token, "", nil),
		http.StatusConflict, "product_in_stock")
	requireError(t,
		server.request(t, http.MethodPut, alertPath, "", "", nil),
		http.StatusUnauthorized, "unauthorized")

	demand := restockDemand(t, server, seller.Token)
	if len(demand) != 1 || demand[0].ProductID != serum.ID || demand[0].Waiting != 2 ||
		demand[0].ProductName != "Restock Serum" {
		t.Fatalf("seller demand = %+v", demand)
	}

	restocked := validProduct("Restock Serum", 690)
	restocked["stock"] = 3
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+serum.ID.Hex(), seller.Token, "", restocked), http.StatusOK)

	stop := runWorkers(t, server)
	defer stop()
	for _, session := range []sessionData{customer, other} {
		notification := waitForNotification(t, server, session.Token, model.NotificationTypeBackInStock)
		if notification.Data["product_id"] != serum.ID.Hex() || notification.Body != "Restock Serum is available again." {
			t.Fatalf("notification = %+v", notification)
		}
	}
	// Later sweeps do not repeat it, and the alert is no longer a subscription.
	time.Sleep(300 * time.Millisecond)
	if count := countNotifications(t, server, customer.Token, model.NotificationTypeBackInStock); count != 1 {
		t.Fatalf("customer got %d back-in-stock notifications, want 1", count)
	}
	if restockSubscribed(t, server.request(t, http.MethodGet, alertPath, customer.Token, "", nil)) {
		t.Fatal("a notified alert should no longer be a subscription")
	}
	if demand := restockDemand(t, server, seller.Token); len(demand) != 0 {
		t.Fatalf("demand after the notification = %+v", demand)
	}
}

func TestRestockAlertNotifiesWhenAReservationIsReleased(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastRestockSweeps)
	seller := login(t, server, testSellerEmail, testPassword)
	buyer := login(t, server, testCustomerEmail, testPassword)
	waiterUser := registerCustomer(t, server, "restock.waiter@example.com")
	waiter := login(t, server, waiterUser.Email, testPassword)

	draft := validProduct("Last Lamp", 900)
	draft["stock"] = 1
	lamp := createProduct(t, server, seller.Token, draft)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", buyer.Token, "", map[string]any{
		"product_id": lamp.ID.Hex(), "quantity": 1,
	}), http.StatusOK)
	checkoutResponse := server.request(t, http.MethodPost, "/api/v1/cart/checkout", buyer.Token,
		"restock-release-checkout-0001", map[string]any{})
	requireSuccess(t, checkoutResponse, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, checkoutResponse.Data, &checkout)
	checkoutID, err := model.IDFromHex(checkout.CheckoutID)
	if err != nil {
		t.Fatalf("parse checkout id: %v", err)
	}

	// The unpaid checkout holds the last lamp, so the product is sold out.
	requireSuccess(t, server.request(t, http.MethodPut,
		"/api/v1/products/"+lamp.ID.Hex()+"/restock-alert", waiter.Token, "", nil), http.StatusOK)

	expiredAt := time.Now().UTC().Add(-time.Minute)
	for _, collection := range []string{"checkout_requests", "stock_reservations"} {
		field := "checkout_id"
		if collection == "checkout_requests" {
			field = "_id"
		}
		if _, err := server.database.Collection(collection).UpdateMany(t.Context(),
			bson.M{field: checkoutID}, bson.M{"$set": bson.M{"expires_at": expiredAt}}); err != nil {
			t.Fatalf("expire %s: %v", collection, err)
		}
	}

	stop := runWorkers(t, server)
	defer stop()
	notification := waitForNotification(t, server, waiter.Token, model.NotificationTypeBackInStock)
	if notification.Data["product_id"] != lamp.ID.Hex() {
		t.Fatalf("notification = %+v", notification)
	}
}

// Restock alerts are personal data: the export includes them and deleting
// the account erases them.
func TestRestockAlertsAreExportedAndErased(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	const email = "restock.privacy@example.com"
	user := registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)
	draft := validProduct("Private Serum", 690)
	draft["stock"] = 0
	serum := createProduct(t, server, seller.Token, draft)
	requireSuccess(t, server.request(t, http.MethodPut,
		"/api/v1/products/"+serum.ID.Hex()+"/restock-alert", customer.Token, "", nil), http.StatusOK)

	exported := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
	requireSuccess(t, exported, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, exported.Data, &export)
	if export.FormatVersion != model.DataExportFormatVersion || len(export.RestockAlerts) != 1 ||
		export.RestockAlerts[0].ProductID != serum.ID || export.RestockAlerts[0].Status != model.RestockAlertWaiting {
		t.Fatalf("export restock alerts = %+v (format %d)", export.RestockAlerts, export.FormatVersion)
	}

	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	remaining, err := server.database.Collection("restock_alerts").CountDocuments(t.Context(), bson.M{"user_id": user.ID})
	if err != nil || remaining != 0 {
		t.Fatalf("restock alerts after account deletion = %d, %v", remaining, err)
	}
	if demand := restockDemand(t, server, seller.Token); len(demand) != 0 {
		t.Fatalf("a deleted customer still counts as demand: %+v", demand)
	}
}

func restockSubscribed(t *testing.T, response apiResponse) bool {
	t.Helper()
	requireSuccess(t, response, http.StatusOK)
	var status model.RestockAlertStatus
	decodeJSON(t, response.Data, &status)
	return status.Subscribed
}

func restockDemand(t *testing.T, server *integrationServer, token string) []model.RestockDemand {
	t.Helper()
	response := server.request(t, http.MethodGet, "/api/v1/seller/restock-demand", token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var demand []model.RestockDemand
	decodeJSON(t, response.Data, &demand)
	return demand
}

func runWorkers(t *testing.T, server *integrationServer) func() {
	t.Helper()
	ctx, cancel := context.WithCancel(t.Context())
	var group sync.WaitGroup
	for _, worker := range server.workers {
		group.Add(1)
		go func(run func(context.Context)) {
			defer group.Done()
			run(ctx)
		}(worker)
	}
	return func() {
		cancel()
		group.Wait()
	}
}

func notificationsOf(t *testing.T, server *integrationServer, token string) []model.AppNotification {
	t.Helper()
	response := server.request(t, http.MethodGet, "/api/v1/notifications", token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var page struct {
		Items []json.RawMessage `json:"items"`
	}
	decodeJSON(t, response.Data, &page)
	notifications := make([]model.AppNotification, 0, len(page.Items))
	for _, raw := range page.Items {
		var notification model.AppNotification
		decodeJSON(t, raw, &notification)
		notifications = append(notifications, notification)
	}
	return notifications
}

func countNotifications(t *testing.T, server *integrationServer, token, kind string) int {
	t.Helper()
	count := 0
	for _, notification := range notificationsOf(t, server, token) {
		if notification.Type == kind {
			count++
		}
	}
	return count
}

func waitForNotification(t *testing.T, server *integrationServer, token, kind string) model.AppNotification {
	t.Helper()
	deadline := time.Now().Add(5 * time.Second)
	for {
		for _, notification := range notificationsOf(t, server, token) {
			if notification.Type == kind {
				return notification
			}
		}
		if time.Now().After(deadline) {
			t.Fatalf("no %s notification within 5s", kind)
		}
		time.Sleep(50 * time.Millisecond)
	}
}
