//go:build integration

package app_test

import (
	"fmt"
	"net/http"
	"sync"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// Several devices and tabs change one cart at the same time, and the app
// reads it meanwhile: every added product must be there afterwards.
func TestConcurrentCartChangesKeepEveryProduct(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	products := make([]model.Product, 8)
	for i := range products {
		products[i] = createProduct(t, server, seller.Token, validProduct(fmt.Sprintf("Concurrent Mug %d", i), 90))
	}
	t.Run("in a cart that exists", func(t *testing.T) {
		customer := login(t, server, testCustomerEmail, testPassword)
		requireSuccess(t, server.request(t, http.MethodGet, "/api/v1/cart", customer.Token, "", nil), http.StatusOK)
		changeCartAtOnce(t, server, customer, products)
	})
	t.Run("in a customer's first cart", func(t *testing.T) {
		user := registerCustomer(t, server, "first.cart@example.com")
		changeCartAtOnce(t, server, login(t, server, user.Email, testPassword), products)
	})
	t.Run("while a checkout takes the first line", func(t *testing.T) {
		customer := login(t, server, registerCustomer(t, server, "racing.checkout@example.com").Email, testPassword)
		add := func(product model.Product) apiResponse {
			return server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
				map[string]any{"product_id": product.ID.Hex(), "quantity": 1})
		}
		requireSuccess(t, add(products[0]), http.StatusOK)
		var wait sync.WaitGroup
		answers := make([]apiResponse, 4)
		for i := range answers {
			wait.Add(1)
			go func() {
				defer wait.Done()
				if i == 0 {
					answers[i] = server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "racing-checkout-key",
						map[string]any{"lines": []map[string]any{{"product_id": products[0].ID.Hex()}}})
					return
				}
				answers[i] = add(products[i])
			}()
		}
		wait.Wait()
		for _, answer := range answers {
			requireSuccess(t, answer, http.StatusOK)
		}
		response := server.request(t, http.MethodGet, "/api/v1/cart", customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var cart model.Cart
		decodeJSON(t, response.Data, &cart)
		for _, item := range cart.Items {
			if item.ProductID == products[0].ID {
				t.Error("the bought product is back in the cart")
			}
		}
		if len(cart.Items) != 3 {
			t.Errorf("the cart holds %d of the 3 products added during the checkout", len(cart.Items))
		}
	})
}

func changeCartAtOnce(t *testing.T, server *integrationServer, customer sessionData, products []model.Product) {
	t.Helper()
	start := make(chan struct{})
	answers := make([]apiResponse, 2*len(products))
	var wait sync.WaitGroup
	for i := range answers {
		wait.Add(1)
		go func() {
			defer wait.Done()
			<-start
			if i%2 == 1 {
				answers[i] = server.request(t, http.MethodGet, "/api/v1/cart", customer.Token, "", nil)
				return
			}
			answers[i] = server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
				map[string]any{"product_id": products[i/2].ID.Hex(), "quantity": 1})
		}()
	}
	close(start)
	wait.Wait()
	for _, answer := range answers {
		requireSuccess(t, answer, http.StatusOK)
	}
	response := server.request(t, http.MethodGet, "/api/v1/cart", customer.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var cart model.Cart
	decodeJSON(t, response.Data, &cart)
	if len(cart.Items) != len(products) {
		t.Fatalf("the cart holds %d of the %d products added at the same time", len(cart.Items), len(products))
	}
}
