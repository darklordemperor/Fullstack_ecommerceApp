//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestSellerUpdatesProductsFromAnEditedFile(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	lamp := createProduct(t, server, seller.Token, validProduct("File Lamp", 150))
	status, _, body := rawGet(t, server, "/api/v1/seller/products/export", seller.Token)
	if status != http.StatusOK {
		t.Fatalf("export: status %d: %s", status, body)
	}
	file := string(body)
	line := lamp.ID.Hex() + ",,File Lamp,,150.00,"
	if !strings.HasPrefix(file, "\ufeffproduct_id,") || !strings.Contains(file, line) {
		t.Fatalf("export:\n%s", file)
	}
	edited := strings.Replace(file, line, lamp.ID.Hex()+",,File Lamp,,99.50,", 1)
	send := func(dryRun bool) model.ProductUpdateResult {
		t.Helper()
		response := server.request(t, http.MethodPost, "/api/v1/seller/products/update-file", seller.Token, "",
			map[string]any{"csv": edited, "dry_run": dryRun})
		requireSuccess(t, response, http.StatusOK)
		var result model.ProductUpdateResult
		decodeJSON(t, response.Data, &result)
		return result
	}
	price := func() int64 {
		response := server.request(t, http.MethodGet, "/api/v1/products/"+lamp.ID.Hex(), "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var product model.Product
		decodeJSON(t, response.Data, &product)
		return product.PriceSatang
	}
	if result := send(true); len(result.Changes) != 1 || result.Updated != 0 || price() != 15000 {
		t.Fatalf("preview = %+v", result)
	}
	if result := send(false); result.Updated != 1 || price() != 9950 {
		t.Fatalf("saved = %+v, price %d", result, price())
	}
	requireError(t, server.request(t, http.MethodPost, "/api/v1/seller/products/update-file", seller.Token, "",
		map[string]any{"csv": "name,price\nx,1\n"}), http.StatusBadRequest, "import_columns")
}
