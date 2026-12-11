//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// A return of some of an order's items refunds their share, leaves the
// order delivered, reverses only that share in the seller ledger and puts
// only those units back into stock.
func TestPartialReturnRefundsTheReturnedShare(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.PlatformCommissionBPS = 500
		cfg.PayoutHoldDays = 0
		cfg.RefundReconcileInterval = 200 * time.Millisecond
	})
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	const email = "partial.return@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	// Two lamps at 100.00 and a shirt at 50.00 in one order.
	lamp := createProduct(t, server, seller.Token, validProduct("Partial lamp", 100))
	shirt := createProduct(t, server, seller.Token, validProduct("Partial shirt", 50))
	for _, line := range []struct {
		product  model.Product
		quantity int
	}{{lamp, 2}, {shirt, 1}} {
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
			map[string]any{"product_id": line.product.ID.Hex(), "quantity": line.quantity}), http.StatusOK)
	}
	response := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "integration-partial-return", map[string]any{})
	requireSuccess(t, response, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, response.Data, &checkout)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
		map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
	orderID, err := model.IDFromHex(checkout.OrderIDs[0])
	if err != nil {
		t.Fatal(err)
	}
	for _, body := range []map[string]any{
		{"status": model.OrderStatusProcessing},
		{"status": model.OrderStatusShipped, "tracking_carrier": "Kerry", "tracking_number": "KER-PARTIAL"},
		{"status": model.OrderStatusDelivered},
	} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+orderID.Hex()+"/fulfillment",
			seller.Token, "", body), http.StatusOK)
	}

	path := "/api/v1/orders/" + orderID.Hex() + "/returns"
	lampLine := func(quantity int) map[string]any {
		return map[string]any{"product_id": lamp.ID.Hex(), "quantity": quantity}
	}
	requireError(t, server.request(t, http.MethodPost, path, customer.Token, "", map[string]any{
		"kind": "refund", "reason": "damaged", "items": []any{lampLine(3)},
	}), http.StatusBadRequest, "invalid_return")

	created := server.request(t, http.MethodPost, path, customer.Token, "", map[string]any{
		"kind": "refund", "reason": "damaged", "items": []any{lampLine(1)},
	})
	requireSuccess(t, created, http.StatusCreated)
	var request model.ReturnRequest
	decodeJSON(t, created.Data, &request)
	if !request.Partial || request.RefundSatang != 10000 || len(request.Items) != 1 ||
		request.Items[0].Quantity != 1 || request.Items[0].Name != "Partial lamp" {
		t.Fatalf("partial return = %+v", request)
	}

	act := func(scope, action, token string, body map[string]any) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/"+scope+request.ID.Hex()+"/"+action, token, "", body)
	}
	requireSuccess(t, act("seller/returns/", "approve", seller.Token, nil), http.StatusOK)
	requireSuccess(t, act("returns/", "shipped", customer.Token, map[string]any{"carrier": "Kerry", "tracking": "KER-BACK"}),
		http.StatusOK)
	received := act("seller/returns/", "received", seller.Token, nil)
	requireSuccess(t, received, http.StatusOK)
	decodeJSON(t, received.Data, &request)
	if request.RefundRequestID == nil {
		t.Fatalf("received return = %+v", request)
	}
	var refund model.RefundRequest
	if err := server.database.Collection("refund_requests").FindOne(t.Context(),
		bson.M{"_id": *request.RefundRequestID}).Decode(&refund); err != nil {
		t.Fatal(err)
	}
	if refund.AmountSatang != 10000 || refund.ItemsSatang != 10000 {
		t.Fatalf("refund request = %+v, want 100.00 for one lamp", refund)
	}

	// Only the returned lamp goes back into stock.
	stock := func(id model.ID) int {
		t.Helper()
		var product struct {
			Stock int `bson:"stock"`
		}
		if err := server.database.Collection("products").FindOne(t.Context(), bson.M{"_id": id}).Decode(&product); err != nil {
			t.Fatal(err)
		}
		return product.Stock
	}
	lampStock, shirtStock := stock(lamp.ID), stock(shirt.ID)
	requireSuccess(t, act("seller/returns/", "restock", seller.Token, nil), http.StatusOK)
	if stock(lamp.ID) != lampStock+1 || stock(shirt.ID) != shirtStock {
		t.Fatalf("stock after restock: lamp %d (was %d), shirt %d (was %d)",
			stock(lamp.ID), lampStock, stock(shirt.ID), shirtStock)
	}

	// The admin approves; the refund completes for 100.00 and the order
	// stays delivered, the seller's balance losing only that share.
	before := payoutSummary(t, server, seller.Token)
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/admin/refund-requests/"+refund.ID.Hex(),
		admin.Token, "", map[string]any{"status": model.RefundStatusApprovedPendingProvider, "resolution": "One lamp damaged"}),
		http.StatusOK)
	stop := runWorkers(t, server)
	defer stop()
	deadline := time.Now().Add(10 * time.Second)
	for {
		// 100.00 of items less 5% commission: 95.00 reversed.
		if summary := payoutSummary(t, server, seller.Token); summary.AvailableSatang == before.AvailableSatang-9500 {
			break
		}
		if time.Now().After(deadline) {
			t.Fatalf("partial reversal never landed: before %+v, now %+v", before, payoutSummary(t, server, seller.Token))
		}
		time.Sleep(100 * time.Millisecond)
	}
	var order struct {
		Status         string `bson:"status"`
		PaymentStatus  string `bson:"payment_status"`
		RefundedSatang int64  `bson:"refunded_satang"`
	}
	if err := server.database.Collection("orders").FindOne(t.Context(), bson.M{"_id": orderID}).Decode(&order); err != nil {
		t.Fatal(err)
	}
	if order.Status != model.OrderStatusDelivered || order.PaymentStatus != model.PaymentStatusPaid || order.RefundedSatang != 10000 {
		t.Fatalf("order after a partial refund = %+v", order)
	}
}
