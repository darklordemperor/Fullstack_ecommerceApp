//go:build integration

package app_test

import (
	"net/http"
	"reflect"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestProductDetails covers who can change specifications and the size table,
// and what keeps them: older apps, price files and copies.
func TestProductDetails(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	draft := validProduct("Linen Shirt", 300)
	draft["specifications"] = []map[string]string{{"name": " Material ", "value": "Linen"}, {"name": "น้ำหนัก", "value": "200 กรัม"}}
	draft["size_table"] = map[string]any{"columns": []string{"Size", "Chest"}, "rows": [][]string{{"S", "90"}, {"M", "96"}}}
	shirt := createProduct(t, server, seller.Token, draft)
	public := "/api/v1/products/" + shirt.ID.Hex()
	path := "/api/v1/seller/products/" + shirt.ID.Hex()
	specifications := []model.ProductSpecification{{Name: "Material", Value: "Linen"}, {Name: "น้ำหนัก", Value: "200 กรัม"}}
	table := &model.SizeTable{Columns: []string{"Size", "Chest"}, Rows: [][]string{{"S", "90"}, {"M", "96"}}}

	read := func(path, token string) model.Product {
		t.Helper()
		response := server.request(t, http.MethodGet, path, token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var product model.Product
		decodeJSON(t, response.Data, &product)
		return product
	}
	requireKept := func(step string, product model.Product) {
		t.Helper()
		if !reflect.DeepEqual(product.Specifications, specifications) || !reflect.DeepEqual(product.SizeTable, table) {
			t.Fatalf("%s: %+v, %+v", step, product.Specifications, product.SizeTable)
		}
	}
	requireKept("shoppers", read(public, ""))

	older := validProduct("Linen Shirt", 320)
	requireSuccess(t, server.request(t, http.MethodPut, public, seller.Token, "", older), http.StatusOK)
	requireKept("an older app's edit", read(path, seller.Token))

	copied := server.request(t, http.MethodPost, path+"/copy", seller.Token, "", nil)
	requireSuccess(t, copied, http.StatusCreated)
	var twin model.Product
	decodeJSON(t, copied.Data, &twin)
	requireKept("copy", read("/api/v1/seller/products/"+twin.ID.Hex(), seller.Token))

	csv := strings.Join([]string{
		"product_id,variant_id,product,variant,price,stock,stock_before",
		shirt.ID.Hex() + ",,Linen Shirt,,310.00,10,10",
	}, "\n")
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/seller/products/update-file", seller.Token, "",
		map[string]any{"csv": csv}), http.StatusOK)
	priced := read(path, seller.Token)
	if priced.PriceSatang != 31_000 {
		t.Fatalf("price = %d", priced.PriceSatang)
	}
	requireKept("price file", priced)

	older["specifications"] = []map[string]string{{"name": "Size", "value": "S"}, {"name": "size", "value": "M"}}
	requireError(t, server.request(t, http.MethodPut, public, seller.Token, "", older),
		http.StatusBadRequest, "invalid_product_details")
	older["specifications"], older["size_table"] = []any{}, map[string]any{"columns": []string{}, "rows": []any{}}
	requireSuccess(t, server.request(t, http.MethodPut, public, seller.Token, "", older), http.StatusOK)
	if cleared := read(path, seller.Token); len(cleared.Specifications) != 0 || cleared.SizeTable != nil {
		t.Fatalf("cleared = %+v, %+v", cleared.Specifications, cleared.SizeTable)
	}
}
