//go:build integration

package app_test

import (
	"context"
	"net/http"
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
)

func TestLoyaltyPointsFromEarningToRefund(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.RestockAlertSweepInterval = 50 * time.Millisecond
		cfg.RefundReconcileInterval = 200 * time.Millisecond
	})
	stop := runWorkers(t, server)
	defer stop()
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	request := validProduct("Points lamp", 1000)
	request["stock"] = 50
	lamp := createProduct(t, server, seller.Token, request)
	orders := server.database.Collection("orders")

	wallet := func() model.PointsWallet {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/users/me/points", customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var wallet model.PointsWallet
		decodeJSON(t, response.Data, &wallet)
		return wallet
	}
	waitFor := func(what string, balance, owed int) {
		t.Helper()
		deadline := time.Now().Add(15 * time.Second)
		for {
			got := wallet()
			if got.Balance == balance && got.Owed == owed {
				return
			}
			if time.Now().After(deadline) {
				t.Fatalf("%s: %+v, want %d points and %d owed", what, got, balance, owed)
			}
			time.Sleep(100 * time.Millisecond)
		}
	}
	buy := func(key string, points int) apiResponse {
		t.Helper()
		return server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token, "integration-points-"+key,
			map[string]any{"product_id": lamp.ID.Hex(), "quantity": 1, "points": points})
	}
	placed := func(response apiResponse) (checkoutData, model.Order) {
		t.Helper()
		requireSuccess(t, response, http.StatusOK)
		var checkout checkoutData
		decodeJSON(t, response.Data, &checkout)
		response = server.request(t, http.MethodGet, "/api/v1/orders/"+checkout.OrderIDs[0], customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var order model.Order
		decodeJSON(t, response.Data, &order)
		return checkout, order
	}
	pay := func(checkout checkoutData) {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
			map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
	}
	refund := func(order model.Order) {
		t.Helper()
		response := server.request(t, http.MethodPost, "/api/v1/orders/"+order.ID.Hex()+"/refund-requests", customer.Token, "",
			map[string]any{"reason": "The lamp does not work at all"})
		requireSuccess(t, response, http.StatusCreated)
		var refund model.RefundRequest
		decodeJSON(t, response.Data, &refund)
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/admin/refund-requests/"+refund.ID.Hex(), admin.Token, "",
			map[string]any{"status": model.RefundStatusApprovedPendingProvider, "resolution": "Broken lamp"}), http.StatusOK)
	}

	deliver := func(order model.Order) {
		t.Helper()
		for _, body := range []map[string]any{
			{"status": model.OrderStatusProcessing},
			{"status": model.OrderStatusShipped, "tracking_carrier": "Kerry", "tracking_number": "KER-POINTS"},
			{"status": model.OrderStatusDelivered},
		} {
			requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+order.ID.Hex()+"/fulfillment",
				seller.Token, "", body), http.StatusOK)
		}
	}
	checkout, first := placed(buy("first", 0))
	pay(checkout)
	deliver(first)
	requireError(t, buy("too-early", 1), http.StatusConflict, "points_unavailable")

	// The days for returns pass: 1,000.00 earn 10 points.
	past := time.Now().UTC().Add(-model.ReturnWindow - time.Hour)
	if _, err := orders.UpdateOne(context.Background(), bson.M{"_id": first.ID}, bson.M{"$set": bson.M{
		"delivered_at": past, "points_due_at": past.Add(model.ReturnWindow),
	}}); err != nil {
		t.Fatal(err)
	}
	waitFor("earned", 10, 0)

	requireError(t, buy("too-many", 11), http.StatusConflict, "points_unavailable")
	requireError(t, buy("negative", -1), http.StatusConflict, "points_unavailable")
	_, second := placed(buy("second", 10))
	if second.TotalSatang != 99_000 || second.PointsDiscountSatang != 1_000 ||
		second.PlatformDiscountSatang != 1_000 || second.SellerDiscountSatang != 0 {
		t.Fatalf("order with points = %+v", second)
	}
	waitFor("spent", 0, 0)
	// The same key with other points is another checkout.
	requireError(t, buy("second", 5), http.StatusConflict, "conflict")

	// Cancelling gives them back.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/orders/"+second.ID.Hex()+"/cancel", customer.Token, "", nil),
		http.StatusOK)
	waitFor("released", 10, 0)

	// The first order is refunded while its points are spent: they are owed.
	checkout, third := placed(buy("third", 10))
	pay(checkout)
	deliver(third)
	refund(first)
	waitFor("taken back", 0, 10)
	// The refund of the third order returns its points, which pay them back.
	refund(third)
	waitFor("returned", 0, 0)
	kinds := []string{}
	for _, entry := range wallet().Entries {
		kinds = append(kinds, entry.Kind)
	}
	if len(kinds) != 6 || kinds[0] != model.PointsReturned || kinds[1] != model.PointsTakenBack || kinds[5] != model.PointsEarned {
		t.Fatalf("history = %v", kinds)
	}
}
