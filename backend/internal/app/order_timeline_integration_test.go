//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestOrderTimelineTimesAndSellerRecipient(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Timeline Lamp", 120))

	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	}), http.StatusOK)
	response := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"integration-timeline-checkout-0001", map[string]any{})
	requireSuccess(t, response, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, response.Data, &checkout)
	orderID := checkout.OrderIDs[0]
	loadOrder := func() model.Order {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/orders/"+orderID, customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var order model.Order
		decodeJSON(t, response.Data, &order)
		return order
	}
	if order := loadOrder(); order.PaidAt != nil || order.ProcessingAt != nil {
		t.Fatalf("an unpaid order has no paid or processing time: %+v", order)
	}

	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
		"reference": checkout.Payment.Reference,
	}), http.StatusOK)
	paid := loadOrder()
	if paid.PaidAt == nil || paid.PaidAt.Before(paid.CreatedAt) {
		t.Fatalf("payment should record paid_at: %+v", paid.PaidAt)
	}

	// The seller sees who to deliver to.
	sellerOrders := server.request(t, http.MethodGet, "/api/v1/seller/orders", seller.Token, "", nil)
	requireSuccess(t, sellerOrders, http.StatusOK)
	var orders []model.Order
	decodeJSON(t, sellerOrders.Data, &orders)
	var forSeller *model.Order
	for i := range orders {
		if orders[i].ID.Hex() == orderID {
			forSeller = &orders[i]
		}
	}
	if forSeller == nil || forSeller.ShippingAddress == nil || forSeller.ShippingAddress.RecipientName == "" ||
		forSeller.DeliveryAddress == "" {
		t.Fatalf("seller orders should carry the delivery recipient: %+v", forSeller)
	}

	fulfil := func(body map[string]any) {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+orderID+"/fulfillment",
			seller.Token, "", body), http.StatusOK)
	}
	fulfil(map[string]any{"status": model.OrderStatusProcessing})
	fulfil(map[string]any{"status": model.OrderStatusShipped, "tracking_carrier": "Thailand Post", "tracking_number": "EF123456789TH"})
	fulfil(map[string]any{"status": model.OrderStatusDelivered})
	done := loadOrder()
	if done.ProcessingAt == nil || done.ShippedAt == nil || done.DeliveredAt == nil ||
		done.ProcessingAt.Before(*done.PaidAt) || done.ShippedAt.Before(*done.ProcessingAt) ||
		done.DeliveredAt.Before(*done.ShippedAt) {
		t.Fatalf("each fulfillment step should record its time in order: %+v %+v %+v",
			done.ProcessingAt, done.ShippedAt, done.DeliveredAt)
	}
	if done.TrackingNumber != "EF123456789TH" {
		t.Fatalf("tracking number not kept: %q", done.TrackingNumber)
	}

	// A cancelled unpaid order records when it was cancelled.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 1,
	}), http.StatusOK)
	response = server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"integration-timeline-checkout-0002", map[string]any{})
	requireSuccess(t, response, http.StatusOK)
	decodeJSON(t, response.Data, &checkout)
	orderID = checkout.OrderIDs[0]
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/orders/"+orderID+"/cancel", customer.Token, "", nil),
		http.StatusOK)
	if cancelled := loadOrder(); cancelled.CancelledAt == nil || cancelled.PaidAt != nil {
		t.Fatalf("cancel should record cancelled_at only: %+v %+v", cancelled.CancelledAt, cancelled.PaidAt)
	}
}
