//go:build integration

package app_test

import (
	"bytes"
	"compress/gzip"
	"fmt"
	"math/rand/v2"
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestResponseSizesStayWithinTheirLimits fills a shop with twenty products
// and a customer with ten orders, reads what the apps' pages ask for, and
// fails when an answer grew past its limit. Raise a limit only on purpose:
// every byte here is sent to every phone that opens the page.
func TestResponseSizesStayWithinTheirLimits(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	products := fillCatalog(t, server, seller.Token)
	fillAccount(t, server, seller.Token, customer.Token, products)

	first := products[0].ID.Hex()
	for _, page := range []struct {
		name, path, token string
		limit             int
	}{
		{"catalog", "/products?page=1&limit=20", "", 57_000},
		{"catalog cards", "/products?page=1&limit=20&view=card", "", 9000},
		{"catalog search", "/products?page=1&limit=20&search=mug&sort=relevance", "", 57_000},
		{"catalog search cards", "/products?page=1&limit=20&search=mug&sort=relevance&view=card", "", 9000},
		{"product", "/products/" + first, "", 3_000},
		{"similar products", "/products/" + first + "/related", "", 29_000},
		{"similar products cards", "/products/" + first + "/related?view=card", "", 9000},
		{"recommendations", "/recommendations", customer.Token, 15_000},
		{"recommendations cards", "/recommendations?view=card", customer.Token, 9000},
		{"shop products", "/sellers/" + products[0].SellerID.Hex() + "/products", "", 57_000},
		{"shop products cards", "/sellers/" + products[0].SellerID.Hex() + "/products?view=card", "", 9000},
		{"wishlist", "/wishlist", customer.Token, 43_000},
		{"wishlist cards", "/wishlist?view=card", customer.Token, 9000},
		{"tab badges", "/users/me/badges", customer.Token, 120},
		{"cart", "/cart", customer.Token, 1_400},
		{"notifications", "/notifications?page=1&limit=20", customer.Token, 6_000},
		{"orders", "/orders?page=1&limit=20", customer.Token, 14_000},
		{"order cards", "/orders?page=1&limit=20&view=card", customer.Token, 6_000},
		{"shop orders", "/seller/orders?page=1&limit=20", seller.Token, 14_000},
		{"own products", "/seller/products?page=1&limit=20", seller.Token, 57_000},
		{"admin products", "/admin/products?page=1&limit=20", admin.Token, 57_000},
		{"shop order cards", "/seller/orders?page=1&limit=20&view=card", seller.Token, 8_000},
		{"admin order cards", "/admin/orders?page=1&limit=20&view=card", admin.Token, 6_500},
		{"admin orders", "/admin/operations/orders?page=1&limit=20", admin.Token, 8_500},
	} {
		response := server.request(t, http.MethodGet, "/api/v1"+page.path, page.token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var compressed bytes.Buffer
		writer, _ := gzip.NewWriterLevel(&compressed, gzip.BestSpeed)
		_, _ = writer.Write(response.body)
		_ = writer.Close()
		t.Logf("%-17s %6d bytes, %5d compressed", page.name, len(response.body), compressed.Len())
		if len(response.body) > page.limit {
			t.Errorf("%s answers %d bytes, its limit is %d", page.name, len(response.body), page.limit)
		}
	}
}

// fillCatalog adds twenty products with a description of about 1,000
// characters, four photos and four variants each.
func fillCatalog(t *testing.T, server *integrationServer, seller string) []model.Product {
	t.Helper()
	random := rand.New(rand.NewPCG(1, 2))
	text := func(length int) string {
		const letters = "etaoinshrdlucmfwypvbgkjqxz"
		var out strings.Builder
		for out.Len() < length {
			for range 2 + random.IntN(8) {
				out.WriteByte(letters[min(random.IntN(26), random.IntN(26))])
			}
			out.WriteByte(' ')
		}
		return strings.TrimSpace(out.String())
	}
	products := make([]model.Product, 0, 20)
	for index := range 20 {
		draft := validProduct(fmt.Sprintf("Coffee mug %02d", index), 250)
		images := make([]string, 4)
		for photo := range images {
			images[photo] = fmt.Sprintf("https://cdn.example.test/images/product/%016x%016x.jpg", random.Uint64(), random.Uint64())
		}
		variants := make([]map[string]any, 4)
		for variant := range variants {
			name := text(6)
			variants[variant] = map[string]any{
				"sku": fmt.Sprintf("MUG-%02d-%d", index, variant), "name": name,
				"options": map[string]string{"color": name}, "price": 250, "stock": 9, "image": images[variant],
			}
		}
		draft["description"], draft["images"], draft["variants"] = text(1000), images, variants
		products = append(products, createProduct(t, server, seller, draft))
	}
	return products
}

// fillAccount gives the customer ten shipped orders, three cart lines and a
// wishlist of fifteen products.
func fillAccount(t *testing.T, server *integrationServer, seller, customer string, products []model.Product) {
	t.Helper()
	call := func(method, path, token, key string, body any) apiResponse {
		t.Helper()
		response := server.request(t, method, "/api/v1"+path, token, key, body)
		if response.status >= http.StatusBadRequest {
			t.Fatalf("%s %s: %d %s", method, path, response.status, response.body)
		}
		return response
	}
	line := func(product model.Product) map[string]any {
		return map[string]any{
			"product_id": product.ID.Hex(), "variant_id": product.Variants[0].ID, "quantity": 1,
		}
	}
	for index, product := range products {
		// The rest stays new to the customer, so that there is something to recommend.
		if index < 15 {
			call(http.MethodPut, "/wishlist/"+product.ID.Hex(), customer, "", nil)
		}
		if index < 5 {
			call(http.MethodPut, "/recently-viewed/"+product.ID.Hex(), customer, "", nil)
		}
		if index < 10 {
			var bought checkoutData
			decodeJSON(t, call(http.MethodPost, "/cart/buy-now", customer,
				fmt.Sprintf("size-test-order-%04d", index), line(product)).Data, &bought)
			call(http.MethodPost, "/payments/mock/confirm", customer, "", map[string]any{
				"reference": bought.Payment.Reference,
			})
		}
	}
	var orders []model.Order
	decodeJSON(t, call(http.MethodGet, "/seller/orders?limit=100", seller, "", nil).Data, &orders)
	if len(orders) != 10 {
		t.Fatalf("the shop has %d orders, want 10", len(orders))
	}
	for _, order := range orders {
		for _, step := range []map[string]any{
			{"status": "processing"},
			{"status": "shipped", "tracking_carrier": "Kerry", "tracking_number": "KER" + order.ID.Hex()},
		} {
			call(http.MethodPut, "/seller/orders/"+order.ID.Hex()+"/fulfillment", seller, "", step)
		}
	}
	for _, product := range products[10:13] {
		call(http.MethodPost, "/cart/add", customer, "", line(product))
	}
}
