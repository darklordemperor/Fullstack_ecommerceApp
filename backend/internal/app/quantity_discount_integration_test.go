//go:build integration

package app_test

import (
	"net/http"
	"strconv"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestQuantityDiscountPricesEveryStepAlike(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	request := validProduct("Discount Mug", 99.99)
	request["stock"] = 50
	product := createProduct(t, server, seller.Token, request)
	path := "/api/v1/seller/products/" + product.ID.Hex()
	discount := func(units, percent int) map[string]any {
		return map[string]any{"min_quantity": units, "discount_percent": percent}
	}
	for _, body := range []map[string]any{discount(1, 10), discount(101, 10), discount(3, 0), discount(3, 91)} {
		requireError(t, server.request(t, http.MethodPut, path+"/quantity-discount", seller.Token, "", body),
			http.StatusBadRequest, "invalid_quantity_discount")
	}
	requireError(t, server.request(t, http.MethodPut, path+"/quantity-discount", customer.Token, "", discount(3, 10)),
		http.StatusForbidden, "forbidden")
	requireSuccess(t, server.request(t, http.MethodPut, path+"/quantity-discount", seller.Token, "", discount(3, 10)),
		http.StatusOK)
	// An edit of the product, which knows nothing of the discount, keeps it.
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+product.ID.Hex(), seller.Token, "", request), http.StatusOK)

	// 99.99 less 10% is 89.991, rounded to 89.99.
	const regular, reduced = int64(9999), int64(8999)
	readLine := func(response apiResponse) model.CartItem {
		t.Helper()
		requireSuccess(t, response, http.StatusOK)
		var cart model.Cart
		decodeJSON(t, response.Data, &cart)
		if len(cart.Items) != 1 {
			t.Fatalf("cart = %+v", cart)
		}
		return cart.Items[0]
	}
	line := readLine(server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
		map[string]any{"product_id": product.ID.Hex(), "quantity": 2}))
	if line.PriceSatang != regular || line.QuantityDiscountPercent != 0 || line.RegularPriceSatang != 0 {
		t.Fatalf("two units = %+v", line)
	}
	line = readLine(server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
		map[string]any{"product_id": product.ID.Hex(), "quantity": 1}))
	if line.PriceSatang != reduced || line.QuantityDiscountPercent != 10 || line.RegularPriceSatang != regular {
		t.Fatalf("three units = %+v", line)
	}

	order := func(response apiResponse) model.Order {
		t.Helper()
		requireSuccess(t, response, http.StatusOK)
		var checkout checkoutData
		decodeJSON(t, response.Data, &checkout)
		response = server.request(t, http.MethodGet, "/api/v1/orders/"+checkout.OrderIDs[0], customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var placed model.Order
		decodeJSON(t, response.Data, &placed)
		return placed
	}
	placed := order(server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token,
		"integration-quantity-cart-"+strconv.Itoa(3), map[string]any{}))
	if placed.SubtotalSatang != 3*reduced || placed.TotalSatang != 3*reduced ||
		placed.Items[0].PriceSatang != reduced || placed.Items[0].QuantityDiscountPercent != 10 {
		t.Fatalf("order = %+v", placed)
	}
	buyNow := func(units int) model.Order {
		return order(server.request(t, http.MethodPost, "/api/v1/cart/buy-now", customer.Token,
			"integration-quantity-now-"+strconv.Itoa(units), map[string]any{"product_id": product.ID.Hex(), "quantity": units}))
	}
	if got := buyNow(4).SubtotalSatang; got != 4*reduced {
		t.Fatalf("buy now = %d", got)
	}

	// A flash sale replaces the discount instead of adding to it.
	now := time.Now().UTC()
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/seller/flash-sales", seller.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "discount_percent": 20, "quantity_limit": 10, "per_customer_limit": 5,
		"starts_at": now, "ends_at": now.Add(2 * time.Hour),
	}), http.StatusCreated)
	sold := buyNow(3)
	if sold.Items[0].PriceSatang != 7999 || sold.Items[0].QuantityDiscountPercent != 0 {
		t.Fatalf("on flash sale = %+v", sold.Items[0])
	}

	response := server.request(t, http.MethodDelete, path+"/quantity-discount", seller.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var plain model.Product
	decodeJSON(t, response.Data, &plain)
	if plain.QuantityDiscount != nil {
		t.Fatalf("discount stayed: %+v", plain.QuantityDiscount)
	}
}
