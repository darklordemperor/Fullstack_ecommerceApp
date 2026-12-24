//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestLowStockAlertTellsTheSellerOnce(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastRestockSweeps)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	draft := validProduct("Running Out Mug", 150)
	draft["stock"] = 7
	mug := createProduct(t, server, seller.Token, draft)
	path := "/api/v1/seller/products/" + mug.ID.Hex() + "/stock-alert"

	requireSuccess(t, server.request(t, http.MethodPut, path, seller.Token, "", map[string]any{"threshold": 5}), http.StatusOK)
	requireError(t, server.request(t, http.MethodPut, path, seller.Token, "", map[string]any{"threshold": 0}), http.StatusBadRequest, "validation_error")
	requireError(t, server.request(t, http.MethodPut, path, customer.Token, "", map[string]any{"threshold": 5}), http.StatusForbidden, "forbidden")
	list := server.request(t, http.MethodGet, "/api/v1/seller/stock-alerts", seller.Token, "", nil)
	requireSuccess(t, list, http.StatusOK)
	var alerts []model.StockAlert
	decodeJSON(t, list.Data, &alerts)
	if len(alerts) != 1 || alerts[0].ProductID != mug.ID || alerts[0].Threshold != 5 {
		t.Fatalf("alerts = %+v", alerts)
	}

	stop := runWorkers(t, server)
	defer stop()
	count := func() int { return countNotifications(t, server, seller.Token, model.NotificationTypeLowStock) }
	time.Sleep(200 * time.Millisecond)
	if got := count(); got != 0 {
		t.Fatalf("%d notifications above the limit", got)
	}
	// Three units go into a checkout, so four are left.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token, "integration-low-stock-0001", map[string]any{
		"product_id": mug.ID.Hex(), "quantity": 3,
	}), http.StatusOK)
	notice := waitForNotification(t, server, seller.Token, model.NotificationTypeLowStock)
	if notice.Body != "Running Out Mug: 4 left." || notice.Data["product_id"] != mug.ID.Hex() || notice.Data["left"] != "4" {
		t.Fatalf("notification = %+v", notice)
	}

	setStock := func(stock int) {
		t.Helper()
		draft["stock"] = stock
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+mug.ID.Hex(), seller.Token, "", draft), http.StatusOK)
		time.Sleep(300 * time.Millisecond)
	}
	setStock(2)
	if got := count(); got != 1 {
		t.Fatalf("%d notifications while it stays low, want 1", got)
	}
	setStock(20)
	setStock(5)
	if got := count(); got != 2 {
		t.Fatalf("%d notifications after a refill and a second fall, want 2", got)
	}
	requireSuccess(t, server.request(t, http.MethodDelete, path, seller.Token, "", nil), http.StatusOK)
	setStock(20)
	setStock(1)
	if got := count(); got != 2 {
		t.Fatalf("%d notifications after the alert was removed, want 2", got)
	}
}

func TestLowStockAlertWatchesEachVariant(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastRestockSweeps)
	seller := login(t, server, testSellerEmail, testPassword)
	draft := validProduct("Sized Shirt", 300)
	variant := func(name string, stock int, active bool) map[string]any {
		return map[string]any{
			"sku": "SHIRT-" + name, "name": name, "options": map[string]string{"size": name},
			"price": 300, "stock": stock, "active": active,
		}
	}
	draft["variants"] = []map[string]any{variant("M", 2, true), variant("L", 9, true), variant("XL", 0, false)}
	shirt := createProduct(t, server, seller.Token, draft)
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/products/"+shirt.ID.Hex()+"/stock-alert",
		seller.Token, "", map[string]any{"threshold": 3}), http.StatusOK)
	stop := runWorkers(t, server)
	defer stop()
	if notice := waitForNotification(t, server, seller.Token, model.NotificationTypeLowStock); notice.Data["left"] != "M 2" {
		t.Fatalf("notification = %+v, want only the active M", notice)
	}
}
