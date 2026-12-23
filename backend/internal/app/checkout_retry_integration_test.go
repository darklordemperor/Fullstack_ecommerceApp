//go:build integration

package app_test

import (
	"net/http"
	"sync"
	"testing"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"

	"ecommerce/backend/internal/domain/model"
)

// A checkout whose answer got lost is sent again with the same key, even
// while the first request still runs. It must never order twice, and a
// finished checkout must say how it ended.
func TestCheckoutRetriesNeverOrderTwice(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Retried Lamp", 120))
	count := func(collection string) int64 {
		t.Helper()
		total, err := server.database.Collection(collection).CountDocuments(t.Context(), bson.M{})
		if err != nil {
			t.Fatal(err)
		}
		return total
	}
	stock := func() int {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex(), "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var current model.Product
		decodeJSON(t, response.Data, &current)
		return current.Stock
	}
	buy := func(key string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token, key,
			map[string]any{"product_id": product.ID.Hex(), "quantity": 1})
	}
	together := func(send func() apiResponse) []checkoutData {
		t.Helper()
		responses := make([]apiResponse, 6)
		var group sync.WaitGroup
		for i := range responses {
			group.Go(func() { responses[i] = send() })
		}
		group.Wait()
		checkouts := make([]checkoutData, len(responses))
		for i, response := range responses {
			requireSuccess(t, response, http.StatusOK)
			decodeJSON(t, response.Data, &checkouts[i])
			if checkouts[i].CheckoutID != checkouts[0].CheckoutID ||
				checkouts[i].Payment.Reference != checkouts[0].Payment.Reference {
				t.Fatalf("retries got different checkouts: %+v and %+v", checkouts[0], checkouts[i])
			}
		}
		return checkouts
	}

	orders, before := count("orders"), stock()
	const buyKey = "integration-retry-buy-0001"
	bought := together(func() apiResponse { return buy(buyKey) })[0]
	if made, left := count("orders")-orders, stock(); made != 1 || left != before-1 {
		t.Fatalf("six simultaneous buy-now retries made %d orders and took %d units", made, before-left)
	}

	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
		map[string]any{"product_id": product.ID.Hex(), "quantity": 2}), http.StatusOK)
	const cartKey = "integration-retry-cart-0001"
	cart := together(func() apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, cartKey, map[string]any{})
	})[0]
	if made, left := count("orders")-orders, stock(); made != 2 || left != before-3 {
		t.Fatalf("six simultaneous cart retries: %d orders in total, %d units taken", made, before-left)
	}

	// Paid, but the app missed it: the retry reports the paid order, even
	// after the reservation time has passed.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "",
		map[string]any{"reference": bought.Payment.Reference}), http.StatusOK)
	checkoutID, err := model.IDFromHex(bought.CheckoutID)
	if err != nil {
		t.Fatal(err)
	}
	if _, err := server.database.Collection("checkout_requests").UpdateOne(t.Context(),
		bson.M{"_id": checkoutID}, bson.M{"$set": bson.M{"expires_at": time.Now().Add(-time.Minute)}}); err != nil {
		t.Fatal(err)
	}
	replay := buy(buyKey)
	requireSuccess(t, replay, http.StatusOK)
	var paid checkoutData
	decodeJSON(t, replay.Data, &paid)
	if paid.CheckoutID != bought.CheckoutID || paid.Payment.Status != model.PaymentStatusPaid {
		t.Fatalf("retry of a paid checkout: %+v", paid)
	}

	// Cancelled: the key can never be paid again, and the answer says so.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/orders/"+cart.OrderIDs[0]+"/cancel",
		customer.Token, "", nil), http.StatusOK)
	requireError(t, server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, cartKey, map[string]any{}),
		http.StatusConflict, "checkout_closed")
	if made := count("orders") - orders; made != 2 {
		t.Fatalf("retries after the end made more orders: %d", made)
	}
}
