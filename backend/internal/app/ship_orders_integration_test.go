//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestShipManyOrders(t *testing.T) {
	const shipPath, filePath = "/api/v1/seller/orders/ship", "/api/v1/seller/orders/ship-file"
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Parcel Mug", 120))
	order := func(key string, pay bool) string {
		response := server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token, key,
			map[string]any{"product_id": product.ID.Hex(), "quantity": 1})
		requireSuccess(t, response, http.StatusOK)
		var checkout checkoutData
		decodeJSON(t, response.Data, &checkout)
		if pay {
			requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
				map[string]any{"reference": checkout.Payment.Reference}), http.StatusOK)
		}
		return checkout.OrderIDs[0]
	}
	paid, accepted := order("integration-ship-many-0001", true), order("integration-ship-many-0002", true)
	unpaid := order("integration-ship-many-0003", false)
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/seller/orders/"+accepted+"/fulfillment", seller.Token, "",
		map[string]any{"status": model.OrderStatusProcessing}), http.StatusOK)

	_, _, body := rawGet(t, server, filePath, seller.Token)
	file := string(body)
	if !strings.Contains(file, paid) || !strings.Contains(file, accepted) || strings.Contains(file, unpaid) ||
		!strings.Contains(file, "1 x Parcel Mug") {
		t.Fatalf("file = %q", file)
	}
	// Filling in the file: every order gets a number, the unpaid one too.
	file = strings.ReplaceAll(strings.ReplaceAll(file, "\r\n", "\n"), "1 x Parcel Mug,,", "1 x Parcel Mug,Kerry,TH-1") +
		unpaid + ",,,Kerry,TH-2\n"
	ship := func(token string, request map[string]any) model.ShipOrdersResult {
		t.Helper()
		response := server.request(t, http.MethodPost, shipPath, token, "", request)
		requireSuccess(t, response, http.StatusOK)
		var result model.ShipOrdersResult
		decodeJSON(t, response.Data, &result)
		return result
	}
	status := func(id string) (found model.Order) {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/orders/"+id, customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		decodeJSON(t, response.Data, &found)
		return found
	}

	checked := ship(seller.Token, map[string]any{"csv": file, "dry_run": true})
	if len(checked.Orders) != 2 || checked.Shipped != 0 || len(checked.Errors) != 1 ||
		checked.Errors[0].Code != model.ShipCodeNotWaiting {
		t.Fatalf("dry run = %+v", checked)
	}
	if got := status(paid).Status; got != model.OrderStatusPaid {
		t.Fatalf("a dry run changed the order to %s", got)
	}

	if done := ship(seller.Token, map[string]any{"csv": file}); done.Shipped != 2 {
		t.Fatalf("shipped = %+v", done)
	}
	for _, id := range []string{paid, accepted} {
		if got := status(id); got.Status != model.OrderStatusShipped || got.TrackingNumber != "TH-1" || got.TrackingCarrier != "Kerry" {
			t.Fatalf("order = %s %s %s", got.Status, got.TrackingCarrier, got.TrackingNumber)
		}
	}
	if again := ship(seller.Token, map[string]any{"csv": file}); again.Shipped != 0 || len(again.Errors) != 3 {
		t.Fatalf("second time = %+v", again)
	}

	// Another shop's orders look like orders that do not exist.
	third := order("integration-ship-many-0004", true)
	list := map[string]any{"orders": []map[string]any{{"order_id": third, "carrier": "Kerry", "tracking_number": "TH-3"}}}
	moveTo := func(shop model.ID) {
		t.Helper()
		id, err := bson.ObjectIDFromHex(third)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := server.database.Collection("orders").UpdateOne(t.Context(),
			bson.M{"_id": id}, bson.M{"$set": bson.M{"seller_id": shop}}); err != nil {
			t.Fatal(err)
		}
	}
	moveTo(model.NewID())
	if foreign := ship(seller.Token, list); foreign.Shipped != 0 || foreign.Errors[0].Code != model.ShipCodeUnknownOrder {
		t.Fatalf("foreign = %+v", foreign)
	}
	moveTo(product.SellerID)
	response := server.request(t, http.MethodGet, "/api/v1/seller/orders/to-ship", seller.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var waiting []model.OrderToShip
	decodeJSON(t, response.Data, &waiting)
	if len(waiting) != 1 || waiting[0].OrderID.Hex() != third || waiting[0].Products != "1 x Parcel Mug" {
		t.Fatalf("waiting = %+v", waiting)
	}
	if done := ship(seller.Token, list); done.Shipped != 1 {
		t.Fatalf("list = %+v", done)
	}
	requireError(t, server.request(t, http.MethodPost, shipPath, seller.Token, "", map[string]any{}),
		http.StatusBadRequest, "import_empty")
	requireError(t, server.request(t, http.MethodPost, shipPath, customer.Token, "", list), http.StatusForbidden, "forbidden")
}
