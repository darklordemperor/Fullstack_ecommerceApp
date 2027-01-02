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

// A shop is out of one product of an order: only that line is cancelled and
// paid back, the rest ships, and what is given back stays apart between them.
func TestShopCancelsSomeLinesOfAPaidOrder(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.RestockAlertSweepInterval = 50 * time.Millisecond
		cfg.RefundReconcileInterval = 200 * time.Millisecond
	})
	stop := runWorkers(t, server)
	defer stop()
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/seller/coupons", seller.Token, "", map[string]any{
		"code": "PART10", "description": "10% off once", "discount_type": "percent", "discount_value": 10,
		"status": "active", "visibility": "public", "per_user_limit": 1,
		"starts_at": time.Now().Add(-time.Hour), "ends_at": time.Now().Add(24 * time.Hour),
	}), http.StatusCreated)
	if _, err := server.database.Collection("point_lots").InsertOne(t.Context(), bson.M{
		"user_id": customer.User.ID, "order_id": model.NewID(), "kind": model.PointsEarned, "points": 20,
		"left": 20, "created_at": time.Now().UTC(), "expires_at": time.Now().UTC().AddDate(0, 6, 0),
	}); err != nil {
		t.Fatal(err)
	}
	products := map[string]model.Product{}
	for name, price := range map[string]float64{"Split lamp": 100, "Split chair": 300} {
		request := validProduct(name, price)
		request["stock"] = 5
		products[name] = createProduct(t, server, seller.Token, request)
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
			"product_id": products[name].ID.Hex(), "quantity": 2,
		}), http.StatusOK)
	}
	lamp, chair := products["Split lamp"], products["Split chair"]
	response := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "integration-split-order",
		map[string]any{"seller_coupon_code": "PART10", "points": 20})
	requireSuccess(t, response, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, response.Data, &checkout)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
		map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
	original := checkout.OrderIDs[0]

	read := func(order string) model.Order {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/orders/"+order, customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var now model.Order
		decodeJSON(t, response.Data, &now)
		return now
	}
	stock := func(product model.Product) int {
		t.Helper()
		var stored struct {
			Stock int `bson:"stock"`
		}
		if err := server.database.Collection("products").FindOne(t.Context(), bson.M{"_id": product.ID}).Decode(&stored); err != nil {
			t.Fatal(err)
		}
		return stored.Stock
	}
	count := func(collection string, filter bson.M) int64 {
		t.Helper()
		n, err := server.database.Collection(collection).CountDocuments(t.Context(), filter)
		if err != nil {
			t.Fatal(err)
		}
		return n
	}
	eventually := func(what string, done func() bool) {
		t.Helper()
		for deadline := time.Now().Add(15 * time.Second); !done(); time.Sleep(100 * time.Millisecond) {
			if time.Now().After(deadline) {
				t.Fatalf("%s did not happen", what)
			}
		}
	}
	balance := func() int {
		response := server.request(t, http.MethodGet, "/api/v1/users/me/points", customer.Token, "", nil)
		var wallet model.PointsWallet
		decodeJSON(t, response.Data, &wallet)
		return wallet.Balance
	}
	cancel := func(products ...model.ID) apiResponse {
		t.Helper()
		items := []map[string]string{}
		for _, id := range products {
			items = append(items, map[string]string{"product_id": id.Hex()})
		}
		return server.request(t, http.MethodPost, "/api/v1/seller/orders/"+original+"/cancel", seller.Token, "",
			map[string]any{"reason": "out_of_stock", "items": items})
	}

	before := read(original)
	if before.SellerDiscountSatang != 8_000 || before.PointsDiscountSatang != 2_000 {
		t.Fatalf("order = %+v", before)
	}
	requireError(t, cancel(lamp.ID, model.NewID()), http.StatusNotFound, "not_found")
	if now := read(original); len(now.Items) != 2 || count("orders", bson.M{"split_from": before.ID}) != 0 {
		t.Fatalf("a refused choice changed the order: %+v", now)
	}

	// Sent twice, as after a lost answer: one split, one refund.
	var answers [2]struct {
		OrderID string `json:"order_id"`
	}
	for i := range answers {
		response := cancel(lamp.ID)
		requireSuccess(t, response, http.StatusOK)
		decodeJSON(t, response.Data, &answers[i])
	}
	part := answers[0].OrderID
	if part == original || part != answers[1].OrderID {
		t.Fatalf("answers = %+v", answers)
	}
	eventually("the refund", func() bool { return read(part).PaymentStatus == model.PaymentStatusRefunded })
	// A quarter of the products: 200 less 20 of the voucher and 5 points.
	split, rest := read(part), read(original)
	if split.TotalSatang != 17_500 || split.PointsDiscountSatang != 500 || split.ShippingCostSatang != 0 ||
		split.SplitFrom.Hex() != original || !split.CreatedAt.Equal(before.CreatedAt) || len(split.Items) != 1 {
		t.Fatalf("split order = %+v", split)
	}
	if rest.Status != model.OrderStatusPaid || rest.PaymentStatus != model.PaymentStatusPaid || len(rest.Items) != 1 ||
		rest.TotalSatang+split.TotalSatang != before.TotalSatang || rest.ShippingCostSatang != before.ShippingCostSatang {
		t.Fatalf("rest of the order = %+v", rest)
	}
	eventually("the points", func() bool { return balance() == 5 })
	if stock(lamp) != 5 || stock(chair) != 3 {
		t.Fatalf("stock = %d and %d, want 5 and 3", stock(lamp), stock(chair))
	}
	for what, n := range map[string]int64{
		"refund": count("refund_requests", bson.M{"by_shop": true, "amount_satang": 17_500}),
		"notice": count("notifications", bson.M{"type": model.NotificationTypeOrderCancelled, "data.split_from_number": bson.M{"$exists": true}}),
		"audit":  count("admin_audit_logs", bson.M{"action": "order.cancelled_by_shop", "metadata.split_from": original}),
		// The voucher still counts as used: the rest has its share.
		"voucher": count("coupon_redemptions", bson.M{"status": model.CouponUsageRedeemed}),
	} {
		if n != 1 {
			t.Errorf("%s: %d, want 1", what, n)
		}
	}

	// The last line is the whole order: no second split, and everything is back.
	requireSuccess(t, cancel(chair.ID), http.StatusOK)
	eventually("the second refund", func() bool { return read(original).PaymentStatus == model.PaymentStatusRefunded })
	eventually("all points", func() bool { return balance() == 20 })
	if stock(lamp) != 5 || stock(chair) != 5 {
		t.Errorf("stock = %d and %d, want 5 each", stock(lamp), stock(chair))
	}
	if n := count("coupon_redemptions", bson.M{"status": model.CouponUsageReleased}); n != 1 {
		t.Errorf("the voucher did not come back")
	}
	if n := count("orders", bson.M{"split_from": before.ID}); n != 1 {
		t.Errorf("%d split orders, want 1", n)
	}
}
