//go:build integration

package app_test

import (
	"fmt"
	"net/http"
	"sync"
	"testing"

	"go.mongodb.org/mongo-driver/v2/bson"

	"ecommerce/backend/internal/adapter/mongodb/repository"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/platform/observability"
)

// Payments only note what they sold; workers add it to sold_count. However
// many workers run at once, every sale must count exactly once.
func TestPaidSalesCountOnceAcrossWorkers(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	const checkouts, quantity = 8, 2
	lamp := validProduct("Popular Lamp", 120)
	lamp["stock"] = checkouts * quantity
	product := createProduct(t, server, seller.Token, lamp)

	references := make([]string, checkouts)
	for i := range references {
		bought := server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token,
			fmt.Sprintf("integration-sales-count-%04d", i),
			map[string]any{"product_id": product.ID.Hex(), "quantity": quantity})
		requireSuccess(t, bought, http.StatusOK)
		var checkout checkoutData
		decodeJSON(t, bought.Data, &checkout)
		references[i] = checkout.Payment.Reference
	}
	var group sync.WaitGroup
	confirmed := make([]apiResponse, checkouts)
	for i, reference := range references {
		group.Go(func() {
			confirmed[i] = server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm",
				customer.Token, "", map[string]any{"reference": reference})
		})
	}
	group.Wait()
	for _, response := range confirmed {
		requireSuccess(t, response, http.StatusOK)
	}

	products := repository.NewProductRepository(server.database)
	soldCount := func() int64 {
		t.Helper()
		current, err := products.FindByID(t.Context(), product.ID)
		if err != nil || current == nil {
			t.Fatalf("read product: %v", err)
		}
		return current.SoldCount
	}
	if sold := soldCount(); sold != 0 {
		t.Fatalf("a payment wrote the product itself: sold_count %d", sold)
	}

	worker := usecase.NewSalesProjectionWorker(products,
		repository.NewMongoTransactionManager(server.database.Client()), 0, observability.Workers{})
	counted, failures := make([]int, 4), make([]error, 4)
	for i := range counted {
		group.Go(func() { counted[i], failures[i] = worker.Project(t.Context()) })
	}
	group.Wait()
	total := 0
	for i := range counted {
		if failures[i] != nil {
			t.Fatalf("project sales: %v", failures[i])
		}
		total += counted[i]
	}
	if sold := soldCount(); total != checkouts || sold != checkouts*quantity {
		t.Fatalf("four workers counted %d checkouts and %d units, want %d and %d",
			total, sold, checkouts, checkouts*quantity)
	}
	if again, err := worker.Project(t.Context()); err != nil || again != 0 {
		t.Fatalf("a second sweep counted %d checkouts (%v)", again, err)
	}
	waiting, err := server.database.Collection("product_sales_projection_events").
		CountDocuments(t.Context(), bson.M{"pending": true})
	if err != nil || waiting != 0 {
		t.Fatalf("%d sales still wait (%v)", waiting, err)
	}
}
