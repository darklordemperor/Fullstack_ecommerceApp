//go:build integration

package app_test

import (
	"net/http"
	"slices"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
)

// TestParcelTracking ships one order with the fake carrier and one with
// another: the first arrives by itself, once, and the second waits for the
// seller.
func TestParcelTracking(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.ParcelTracker, cfg.ParcelSweepInterval, cfg.ParcelFakeDelivery = "fake", 100*time.Millisecond, 2*time.Second
	})
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)

	response := server.request(t, http.MethodGet, "/api/v1/seller/parcel-carriers", seller.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var carriers []string
	decodeJSON(t, response.Data, &carriers)
	if !slices.Equal(carriers, []string{"Demo Express"}) {
		t.Fatalf("carriers = %v", carriers)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/seller/parcel-carriers", customer.Token, "", nil),
		http.StatusForbidden, "forbidden")

	product := createProduct(t, server, seller.Token, validProduct("Tracked lamp", 100))
	ship := func(key, carrier string) string {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
			map[string]any{"product_id": product.ID.Hex(), "quantity": 1}), http.StatusOK)
		response := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "parcel-checkout-"+key, map[string]any{})
		requireSuccess(t, response, http.StatusOK)
		var checkout checkoutData
		decodeJSON(t, response.Data, &checkout)
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
			map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
		for _, body := range []map[string]any{
			{"status": model.OrderStatusProcessing},
			{"status": model.OrderStatusShipped, "tracking_carrier": carrier, "tracking_number": "NO-" + key},
		} {
			requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+checkout.OrderIDs[0]+"/fulfillment",
				seller.Token, "", body), http.StatusOK)
		}
		return checkout.OrderIDs[0]
	}
	followed, manual := ship("0001", "demo express"), ship("0002", "Kerry")
	load := func(id string) model.Order {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/orders/"+id, customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var order model.Order
		decodeJSON(t, response.Data, &order)
		return order
	}

	// Two sets of workers, as two servers would run.
	stop, stopSecond := runWorkers(t, server), runWorkers(t, server)
	deadline := time.Now().Add(20 * time.Second)
	for load(followed).Status != model.OrderStatusDelivered && time.Now().Before(deadline) {
		time.Sleep(100 * time.Millisecond)
	}
	stop()
	stopSecond()

	order := load(followed)
	if order.Status != model.OrderStatusDelivered || order.DeliveredAt == nil || order.TrackingCarrier != "Demo Express" {
		t.Fatalf("followed order: %+v", order)
	}
	steps := []string{}
	for _, event := range order.ParcelEvents {
		steps = append(steps, event.Status)
	}
	if !slices.Equal(steps, []string{model.ParcelPickedUp, model.ParcelInTransit, model.ParcelOutForDelivery}) {
		t.Fatalf("steps = %v", steps)
	}
	if order := load(manual); order.Status != model.OrderStatusShipped || len(order.ParcelEvents) != 0 {
		t.Fatalf("another carrier's parcel changed by itself: %+v", order)
	}
	// Delivery through the tracker books the sale like the seller's own step,
	// once for both sets of workers.
	if balance := payoutSummary(t, server, seller.Token); balance.PendingSatang+balance.AvailableSatang != 10000 {
		t.Fatalf("delivery should book one sale of 100 baht: %+v", balance)
	}
}
