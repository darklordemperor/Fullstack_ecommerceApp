//go:build integration

package app_test

import (
	"context"
	"net/http"
	"sync"
	"testing"
	"time"

	"ecommerce/backend/internal/adapter/mongodb/repository"
	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestShopCancelsPaidOrder(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.RestockAlertSweepInterval = 50 * time.Millisecond
		cfg.RefundReconcileInterval = 200 * time.Millisecond
	})
	stop := runWorkers(t, server)
	defer stop()
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/seller/coupons", seller.Token, "", map[string]any{
		"code": "ONCE10", "description": "10% off once", "discount_type": "percent", "discount_value": 10,
		"status": "active", "visibility": "public", "per_user_limit": 1,
		"starts_at": time.Now().Add(-time.Hour), "ends_at": time.Now().Add(24 * time.Hour),
	}), http.StatusCreated)
	request := validProduct("Cancelled lamp", 100)
	request["stock"] = 5
	lamp := createProduct(t, server, seller.Token, request)

	if _, err := server.database.Collection("point_lots").InsertOne(t.Context(), bson.M{
		"user_id": customer.User.ID, "order_id": model.NewID(), "kind": model.PointsEarned, "points": 7,
		"left": 7, "created_at": time.Now().UTC(), "expires_at": time.Now().UTC().AddDate(0, 6, 0),
	}); err != nil {
		t.Fatal(err)
	}
	balance := func() int {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/users/me/points", customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var wallet model.PointsWallet
		decodeJSON(t, response.Data, &wallet)
		return wallet.Balance
	}

	buy := func(key string) model.ID {
		t.Helper()
		response := server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token, "integration-shop-cancel-"+key,
			map[string]any{"product_id": lamp.ID.Hex(), "quantity": 2, "seller_coupon_code": "ONCE10", "points": 7})
		requireSuccess(t, response, http.StatusOK)
		var checkout checkoutData
		decodeJSON(t, response.Data, &checkout)
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
			map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
		id, err := model.IDFromHex(checkout.OrderIDs[0])
		if err != nil {
			t.Fatal(err)
		}
		return id
	}
	cancel := func(token string, order model.ID, reason string) apiResponse {
		t.Helper()
		return server.request(t, http.MethodPost, "/api/v1/seller/orders/"+order.Hex()+"/cancel", token, "",
			map[string]any{"reason": reason})
	}
	read := func(order model.ID) model.Order {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/orders/"+order.Hex(), customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var now model.Order
		decodeJSON(t, response.Data, &now)
		return now
	}
	count := func(collection string, filter bson.M) int64 {
		t.Helper()
		n, err := server.database.Collection(collection).CountDocuments(context.Background(), filter)
		if err != nil {
			t.Fatal(err)
		}
		return n
	}

	first := buy("first")
	if left := balance(); left != 0 {
		t.Fatalf("%d points left after spending them all", left)
	}
	requireError(t, cancel(seller.Token, first, "changed_mind"), http.StatusBadRequest, "invalid_cancel_reason")
	requireError(t, cancel(customer.Token, first, "out_of_stock"), http.StatusForbidden, "forbidden")
	// Sent twice, as after a lost answer.
	for range 2 {
		requireSuccess(t, cancel(seller.Token, first, "out_of_stock"), http.StatusOK)
	}
	deadline := time.Now().Add(15 * time.Second)
	for read(first).PaymentStatus != model.PaymentStatusRefunded {
		if time.Now().After(deadline) {
			t.Fatalf("the refund did not complete: %+v", read(first))
		}
		time.Sleep(100 * time.Millisecond)
	}
	order := read(first)
	if order.Status != model.OrderStatusRefunded || order.CancelReason != "out_of_stock" ||
		order.CancelledAt == nil || order.SellerDiscountSatang != 2000 || order.PointsDiscountSatang != 700 {
		t.Fatalf("order = %+v", order)
	}
	for balance() != 7 {
		if time.Now().After(deadline) {
			t.Fatalf("%d points, want the 7 spent ones back", balance())
		}
		time.Sleep(100 * time.Millisecond)
	}
	var stored struct {
		Stock int `bson:"stock"`
	}
	if err := server.database.Collection("products").FindOne(t.Context(), bson.M{"_id": lamp.ID}).Decode(&stored); err != nil {
		t.Fatal(err)
	}
	if stored.Stock != 5 {
		t.Fatalf("stock = %d, want all 5 back", stored.Stock)
	}
	for what, n := range map[string]int64{
		"refund":   count("refund_requests", bson.M{"order_id": first, "by_shop": true, "status": model.RefundStatusCompleted, "amount_satang": order.TotalSatang}),
		"audit":    count("admin_audit_logs", bson.M{"target_id": first, "action": "order.cancelled_by_shop"}),
		"notice":   count("notifications", bson.M{"user_id": customer.User.ID, "type": model.NotificationTypeOrderCancelled}),
		"movement": count("inventory_movements", bson.M{"reason": "shop_cancelled", "delta": 2}),
	} {
		if n != 1 {
			t.Errorf("%s: %d, want 1", what, n)
		}
	}
	if sales := count("seller_ledger", bson.M{"order_id": first}); sales != 0 {
		t.Errorf("the shop's ledger has %d entries for an order that never shipped", sales)
	}

	// The coupon works once in all, so this needs it back. A shipped order stays.
	second := buy("second")
	for _, step := range []map[string]any{
		{"status": model.OrderStatusProcessing},
		{"status": model.OrderStatusShipped, "tracking_carrier": "Thailand Post", "tracking_number": "TH1"},
	} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+second.Hex()+"/fulfillment",
			seller.Token, "", step), http.StatusOK)
	}
	requireError(t, cancel(seller.Token, second, "out_of_stock"), http.StatusConflict, "order_cancel_closed")
}

// A voucher of the marketplace covers the orders of two shops. It comes back
// only when both are cancelled, also when that happens at the same time.
func TestCouponComesBackWithTheLastCancelledOrder(t *testing.T) {
	server := newIntegrationServer(t)
	coupons := repository.NewCouponRepository(server.database)
	tx := repository.NewMongoTransactionManager(server.database.Client())
	couponID, userID := model.NewID(), model.NewID()
	now := time.Now().UTC()
	insert := func(collection string, document bson.M) {
		t.Helper()
		if _, err := server.database.Collection(collection).InsertOne(t.Context(), document); err != nil {
			t.Fatal(err)
		}
	}
	insert("coupons", bson.M{"_id": couponID, "code": "BOTH", "used_count": 3, "redeemed_budget_satang": int64(900)})
	insert("coupon_user_counters", bson.M{"coupon_id": couponID, "user_id": userID, "used_count": 2})
	for _, key := range []string{"one-cancelled", "both-cancelled"} {
		insert("coupon_redemptions", bson.M{
			"coupon_id": couponID, "user_id": userID, "checkout_key": key, "discount_satang": int64(300),
			"status": model.CouponUsageRedeemed, "created_at": now, "updated_at": now,
		})
	}
	giveBack := func(key string) error {
		return tx.WithinTransaction(context.Background(), func(ctx context.Context) error {
			return coupons.GiveBack(ctx, key, couponID, model.NewID(), 2)
		})
	}
	if err := giveBack("one-cancelled"); err != nil {
		t.Fatal(err)
	}
	var shops sync.WaitGroup
	for range 2 {
		shops.Go(func() {
			if err := giveBack("both-cancelled"); err != nil {
				t.Error(err)
			}
		})
	}
	shops.Wait()

	for _, want := range []struct {
		collection string
		filter     bson.M
	}{
		{"coupons", bson.M{"_id": couponID, "used_count": 2, "redeemed_budget_satang": 600}},
		{"coupon_user_counters", bson.M{"user_id": userID, "used_count": 1}},
		{"coupon_redemptions", bson.M{"checkout_key": "one-cancelled", "status": model.CouponUsageRedeemed}},
		{"coupon_redemptions", bson.M{"checkout_key": "both-cancelled", "status": model.CouponUsageReleased}},
	} {
		if n, err := server.database.Collection(want.collection).CountDocuments(t.Context(), want.filter); err != nil || n != 1 {
			t.Errorf("%s %v: %d, %v; want 1", want.collection, want.filter, n, err)
		}
	}
}
