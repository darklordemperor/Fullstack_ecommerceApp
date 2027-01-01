//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/adapter/mongodb/repository"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestShipAlertQueries checks out with a shop that says how long it packs, and
// looks for the order the way the workers do. They only speak from 9 in the
// morning, so the rules about time are in the unit test.
func TestShipAlertQueries(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/profile", seller.Token, "",
		map[string]any{"packing_days": 2, "delivery_min_days": 1, "delivery_max_days": 3}), http.StatusOK)
	_, order := createPaidOrder(t, server, seller, customer, "Slow lamp")
	shipBy := model.BangkokDay(time.Now().AddDate(0, 0, 2))

	var page []model.OrderCard
	list := server.request(t, http.MethodGet, "/api/v1/seller/orders?view=card", seller.Token, "", nil)
	requireSuccess(t, list, http.StatusOK)
	decodeJSON(t, list.Data, &page)
	if len(page) != 1 || page[0].ShipBy != shipBy {
		t.Fatalf("the shop should see %s: %+v", shipBy, page)
	}

	alerts := repository.NewShipAlertRepository(server.database)
	due := func(alert, day string, placedBefore time.Time) int {
		t.Helper()
		orders, err := alerts.Due(t.Context(), alert, day, placedBefore, 10)
		if err != nil {
			t.Fatal(err)
		}
		return len(orders)
	}
	later, yesterday := time.Now().Add(time.Hour), model.BangkokDay(time.Now().AddDate(0, 0, 1))
	if due(model.ShipAlertShop, yesterday, later) != 0 || due(model.ShipAlertShop, shipBy, order.CreatedAt) != 0 ||
		due(model.ShipAlertShop, shipBy, later) != 1 {
		t.Fatal("the order is due on its day, once it is older than the limit")
	}
	if count, err := alerts.CountDue(t.Context(), seller.User.ID, shipBy); err != nil || count != 1 {
		t.Fatalf("orders to ship = %d, %v", count, err)
	}
	if err := alerts.SetNext(t.Context(), []model.ID{order.ID}, model.ShipAlertCustomer); err != nil {
		t.Fatal(err)
	}
	if due(model.ShipAlertShop, shipBy, later) != 0 || due(model.ShipAlertCustomer, shipBy, later) != 1 {
		t.Fatal("the customer is next")
	}
	if err := alerts.SetNext(t.Context(), []model.ID{order.ID}, ""); err != nil {
		t.Fatal(err)
	}
	left, err := server.database.Collection("orders").CountDocuments(t.Context(), bson.M{"ship_alert": bson.M{"$exists": true}})
	if err != nil || left != 0 {
		t.Fatalf("still waiting: %d, %v", left, err)
	}
}
