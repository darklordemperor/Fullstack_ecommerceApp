//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestScheduledProducts keeps a planned product out of the shop until its
// time, and tells followers once: then, or when it is shown early.
func TestScheduledProducts(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastRestockSweeps)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	requireSuccess(t, server.request(t, http.MethodPut,
		"/api/v1/sellers/"+seller.User.ID.Hex()+"/follow", customer.Token, "", nil), http.StatusOK)
	schedule := func(name string, at time.Time) model.Product {
		draft := validProduct(name, 150)
		draft["publish_at"] = at
		return createProduct(t, server, seller.Token, draft)
	}
	page := func(product model.Product) int {
		return server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex(), "", "", nil).status
	}
	news := func(product model.Product) int {
		count := 0
		for _, notice := range notificationsOf(t, server, customer.Token) {
			if notice.Type == model.NotificationTypeProduct && notice.Data["product_id"] == product.ID.Hex() {
				count++
			}
		}
		return count
	}
	eventually := func(what string, reached func() bool) {
		t.Helper()
		for deadline := time.Now().Add(5 * time.Second); !reached(); time.Sleep(50 * time.Millisecond) {
			if time.Now().After(deadline) {
				t.Fatalf("not in time: %s", what)
			}
		}
	}
	past := validProduct("Yesterday Lamp", 150)
	past["publish_at"] = time.Now().Add(-time.Hour)
	requireError(t, server.request(t, http.MethodPost, "/api/v1/products", seller.Token, "", past),
		http.StatusBadRequest, "invalid_publish_time")

	tomorrow := time.Now().Add(24 * time.Hour)
	lamp, early := schedule("New Year Lamp", tomorrow), schedule("Early Lamp", tomorrow)
	if !lamp.Hidden || lamp.PublishAt == nil {
		t.Fatalf("product = %+v", lamp)
	}
	stop := runWorkers(t, server)
	defer stop()
	time.Sleep(300 * time.Millisecond)
	if page(lamp) != http.StatusNotFound || news(lamp) != 0 {
		t.Fatal("a planned product must wait for its time")
	}

	// Its time comes.
	if _, err := server.database.Collection("products").UpdateOne(t.Context(),
		bson.M{"_id": lamp.ID}, bson.M{"$set": bson.M{"publish_at": time.Now().Add(-time.Second)}}); err != nil {
		t.Fatal(err)
	}
	eventually("the page", func() bool { return page(lamp) == http.StatusOK })
	eventually("the news", func() bool { return news(lamp) == 1 })

	hidden := func(product model.Product, method string, body any) model.Product {
		t.Helper()
		response := server.request(t, method, "/api/v1/seller/products/"+product.ID.Hex()+"/hidden", seller.Token, "", body)
		requireSuccess(t, response, http.StatusOK)
		var saved model.Product
		decodeJSON(t, response.Data, &saved)
		return saved
	}
	// The seller shows the other one early.
	if shown := hidden(early, http.MethodDelete, nil); shown.Hidden || shown.PublishAt != nil {
		t.Fatalf("shown = %+v", shown)
	}
	eventually("the early news", func() bool { return news(early) == 1 })

	// Followers know the lamp already: a second start is no news.
	if saved := hidden(lamp, http.MethodPut, map[string]any{"publish_at": time.Now().Add(400 * time.Millisecond)}); saved.PublishAt == nil {
		t.Fatalf("scheduled again = %+v", saved)
	}
	if page(lamp) != http.StatusNotFound {
		t.Fatal("a product scheduled again is still on sale")
	}
	eventually("the second start", func() bool { return page(lamp) == http.StatusOK })
	time.Sleep(300 * time.Millisecond)
	if got := news(lamp); got != 1 {
		t.Fatalf("%d notifications about one product", got)
	}

	// Hiding without a time drops the plan.
	hidden(early, http.MethodPut, map[string]any{"publish_at": tomorrow})
	if saved := hidden(early, http.MethodPut, nil); !saved.Hidden || saved.PublishAt != nil {
		t.Fatalf("plan not dropped: %+v", saved)
	}
}
