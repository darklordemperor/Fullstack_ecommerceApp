//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestAdminReconcilesStuckReservations(t *testing.T) {
	server := newIntegrationServer(t)
	admin := login(t, server, testAdminEmail, testPassword)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Recovery Lamp", 80))
	now := time.Now().UTC()

	insertCheckout := func(paymentStatus string) model.ID {
		t.Helper()
		checkoutID := model.NewID()
		reservation := model.StockReservation{
			ID: model.NewID(), CheckoutID: checkoutID, UserID: customer.User.ID,
			SellerID: seller.User.ID, ProductID: product.ID, ProductName: product.Name,
			Quantity: 1, Status: model.StockReservationReserved,
			ExpiresAt: now.Add(-10 * time.Minute), CreatedAt: now.Add(-25 * time.Minute),
			UpdatedAt: now.Add(-25 * time.Minute),
		}
		if _, err := server.database.Collection("stock_reservations").InsertOne(t.Context(), reservation); err != nil {
			t.Fatal(err)
		}
		if _, err := server.database.Collection("checkout_requests").InsertOne(t.Context(), model.CheckoutRequest{
			ID: checkoutID, UserID: customer.User.ID, Key: "recovery-" + checkoutID.Hex(),
			Fingerprint: "fixture", OrderIDs: []model.ID{model.NewID()}, OrderCount: 1,
			TotalSatang: 8000, PaymentStatus: paymentStatus,
			ExpiresAt: reservation.ExpiresAt, CreatedAt: reservation.CreatedAt, UpdatedAt: reservation.UpdatedAt,
		}); err != nil {
			t.Fatal(err)
		}
		return checkoutID
	}
	reconcile := func(checkoutID model.ID) string {
		t.Helper()
		response := server.request(t, http.MethodPost,
			"/api/v1/admin/operations/reservations/"+checkoutID.Hex()+"/reconcile", admin.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var result struct {
			Outcome string `json:"outcome"`
		}
		decodeJSON(t, response.Data, &result)
		return result.Outcome
	}
	reservationStatus := func(checkoutID model.ID) string {
		t.Helper()
		var reservation model.StockReservation
		if err := server.database.Collection("stock_reservations").
			FindOne(t.Context(), bson.M{"checkout_id": checkoutID}).Decode(&reservation); err != nil {
			t.Fatal(err)
		}
		return reservation.Status
	}

	expired := insertCheckout(model.PaymentStatusPending)
	if outcome := reconcile(expired); outcome != "released" {
		t.Fatalf("expired unpaid checkout: outcome %q", outcome)
	}
	if status := reservationStatus(expired); status != model.StockReservationReleased {
		t.Fatalf("expired checkout reservation is %q", status)
	}
	if outcome := reconcile(expired); outcome != "nothing_to_do" {
		t.Fatalf("second reconcile: outcome %q", outcome)
	}

	paid := insertCheckout(model.PaymentStatusPaid)
	if outcome := reconcile(paid); outcome != "committed" {
		t.Fatalf("paid checkout: outcome %q", outcome)
	}
	if status := reservationStatus(paid); status != model.StockReservationCommitted {
		t.Fatalf("paid checkout reservation is %q", status)
	}

	missing := server.request(t, http.MethodPost,
		"/api/v1/admin/operations/reservations/"+model.NewID().Hex()+"/reconcile", admin.Token, "", nil)
	requireError(t, missing, http.StatusNotFound, "not_found")
	requireError(t, server.request(t, http.MethodPost,
		"/api/v1/admin/operations/reservations/"+paid.Hex()+"/reconcile", customer.Token, "", nil),
		http.StatusForbidden, "forbidden")

	if actions := auditActions(t, server, admin.Token); actions["reservation.reconciled"] != 3 {
		t.Fatalf("audit actions = %v", actions)
	}
}

func TestAdminReplaysDeadLetteredOutboxEvents(t *testing.T) {
	server := newIntegrationServer(t)
	admin := login(t, server, testAdminEmail, testPassword)
	seller := login(t, server, testSellerEmail, testPassword)
	now := time.Now().UTC()
	event := model.NotificationOutboxEvent{
		ID: model.NewID(), EventKey: "product-created:dead-fixture", SellerID: seller.User.ID,
		Type: "follower_new_product", Title: "New product", Body: "A new product",
		Data: map[string]string{}, Status: model.NotificationOutboxDead, Attempts: 10,
		AvailableAt: now.Add(-time.Hour), LastError: "seller profile lookup failed",
		CreatedAt: now.Add(-time.Hour), UpdatedAt: now.Add(-time.Minute),
	}
	if _, err := server.database.Collection("notification_outbox").InsertOne(t.Context(), event); err != nil {
		t.Fatal(err)
	}
	list := func(status string) model.AdminOutboxEventPage {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/admin/operations/outbox?status="+status, admin.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.AdminOutboxEventPage
		decodeJSON(t, response.Data, &page)
		return page
	}
	dead := list("dead")
	if dead.Meta.Total != 1 || dead.Items[0].ID != event.ID || dead.Items[0].LastError == "" || dead.Items[0].Attempts != 10 {
		t.Fatalf("dead letters = %+v", dead)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/admin/operations/outbox?status=completed", admin.Token, "", nil),
		http.StatusBadRequest, "bad_request")

	replayPath := "/api/v1/admin/operations/outbox/" + event.ID.Hex() + "/replay"
	requireSuccess(t, server.request(t, http.MethodPost, replayPath, admin.Token, "", nil), http.StatusOK)
	if page := list("dead"); page.Meta.Total != 0 {
		t.Fatalf("a replayed event must leave the dead letters: %+v", page)
	}
	var stored model.NotificationOutboxEvent
	if err := server.database.Collection("notification_outbox").
		FindOne(t.Context(), bson.M{"_id": event.ID}).Decode(&stored); err != nil {
		t.Fatal(err)
	}
	if stored.Status != model.NotificationOutboxPending || stored.Attempts != 0 ||
		stored.LastError != "" || stored.AvailableAt.After(time.Now().UTC()) {
		t.Fatalf("replayed event = %+v", stored)
	}
	requireError(t, server.request(t, http.MethodPost, replayPath, admin.Token, "", nil), http.StatusNotFound, "not_found")
	if actions := auditActions(t, server, admin.Token); actions["outbox_event.replayed"] != 1 {
		t.Fatalf("audit actions = %v", actions)
	}
}

func auditActions(t *testing.T, server *integrationServer, token string) map[string]int {
	t.Helper()
	response := server.request(t, http.MethodGet, "/api/v1/admin/audit-logs?limit=100", token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var logs struct {
		Items []model.AdminAuditLog `json:"items"`
	}
	decodeJSON(t, response.Data, &logs)
	actions := map[string]int{}
	for _, entry := range logs.Items {
		actions[entry.Action]++
	}
	return actions
}
