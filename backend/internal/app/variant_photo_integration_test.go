//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestVariantPhoto follows the photo of a variant from the product into the
// cart and the order, and through an edit by an app that does not know it.
func TestVariantPhoto(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	const red, blue = "https://example.com/red.jpg", "https://example.com/blue.jpg"
	variant := func(id, name string, image any) map[string]any {
		draft := map[string]any{"id": id, "sku": id, "name": name, "price": 90, "stock": 5}
		if image != nil {
			draft["image"] = image
		}
		return draft
	}
	draft := validProduct("Stoneware mug", 90)
	draft["images"] = []string{red, blue}
	draft["variants"] = []map[string]any{variant("mug-red", "Red", nil), variant("mug-blue", "Blue", "https://example.com/other.jpg")}
	requireError(t, server.request(t, http.MethodPost, "/api/v1/products", seller.Token, "", draft),
		http.StatusBadRequest, "bad_request")
	draft["variants"] = []map[string]any{variant("mug-red", "Red", nil), variant("mug-blue", "Blue", blue)}
	product := createProduct(t, server, seller.Token, draft)

	// An older app sends the variants back without their photos.
	draft["variants"] = []map[string]any{variant("mug-red", "Red", nil), variant("mug-blue", "Blue mug", nil)}
	edited := server.request(t, http.MethodPut, "/api/v1/products/"+product.ID.Hex(), seller.Token, "", draft)
	requireSuccess(t, edited, http.StatusOK)
	decodeJSON(t, edited.Data, &product)
	if product.Variants[0].Image != "" || product.Variants[1].Image != blue {
		t.Fatalf("variants = %+v", product.Variants)
	}

	registerCustomer(t, server, "variant.photo.customer@example.com")
	customer := login(t, server, "variant.photo.customer@example.com", testPassword)
	for _, id := range []string{"mug-red", "mug-blue"} {
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "",
			map[string]any{"product_id": product.ID.Hex(), "variant_id": id, "quantity": 1}), http.StatusOK)
	}
	var cart model.Cart
	response := server.request(t, http.MethodGet, "/api/v1/cart", customer.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	decodeJSON(t, response.Data, &cart)
	if len(cart.Items) != 2 || cart.Items[0].Image != red || cart.Items[1].Image != blue {
		t.Fatalf("cart = %+v", cart.Items)
	}

	checkedOut := server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, "integration-variant-photo", map[string]any{})
	requireSuccess(t, checkedOut, http.StatusOK)
	var checkout checkoutData
	decodeJSON(t, checkedOut.Data, &checkout)
	placed := server.request(t, http.MethodGet, "/api/v1/orders/"+checkout.OrderIDs[0], customer.Token, "", nil)
	requireSuccess(t, placed, http.StatusOK)
	var order model.Order
	decodeJSON(t, placed.Data, &order)
	if len(order.Items) != 2 || order.Items[1].Image != blue {
		t.Fatalf("order = %+v", order.Items)
	}
}
