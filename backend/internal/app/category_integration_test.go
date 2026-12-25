//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestAdminsManageProductCategories(t *testing.T) {
	server := newIntegrationServer(t)
	admin := login(t, server, testAdminEmail, testPassword)
	seller := login(t, server, testSellerEmail, testPassword)
	list := func() model.ProductCategoryList {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/categories", "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var list model.ProductCategoryList
		decodeJSON(t, response.Data, &list)
		return list
	}
	save := func(token string, version int64, items []model.ProductCategory) apiResponse {
		t.Helper()
		return server.request(t, http.MethodPut, "/api/v1/admin/categories", token, "",
			model.ProductCategoryList{Version: version, Items: items})
	}
	importLamp := func(category string) model.ProductImportResult {
		t.Helper()
		response := server.request(t, http.MethodPost, "/api/v1/seller/products/import", seller.Token, "",
			model.ProductImportRequest{CSV: "name,description,category,price,stock\nLamp " + category + ",Warm," + category + ",100,1\n"})
		// 201 when something was added, 200 when every row was refused.
		if response.status != http.StatusOK && response.status != http.StatusCreated {
			t.Fatalf("import = %d %s", response.status, response.body)
		}
		var result model.ProductImportResult
		decodeJSON(t, response.Data, &result)
		return result
	}

	first := list()
	if first.Version != 0 || len(first.Items) != 5 {
		t.Fatalf("first list = %+v", first)
	}
	requireError(t, save(seller.Token, 0, first.Items), http.StatusForbidden, "forbidden")

	// Fashion moves to the front with new names, Beauty goes, Home comes.
	changed := []model.ProductCategory{
		{Code: "Fashion", NameEN: "Clothing", NameTH: "เสื้อผ้า"},
		first.Items[0], first.Items[2], first.Items[3],
		{NameEN: "Home", NameTH: "บ้าน"},
	}
	requireSuccess(t, save(admin.Token, 0, changed), http.StatusOK)
	second := list()
	if second.Version != 1 || len(second.Items) != 5 || second.Items[0] != changed[0] || second.Items[4].Code != "Home" {
		t.Fatalf("second list = %+v", second)
	}
	// Someone who still sees the first list must not undo this.
	requireError(t, save(admin.Token, 0, first.Items), http.StatusConflict, "categories_changed")

	if result := importLamp("เสื้อผ้า"); len(result.Products) != 1 || result.Products[0].Category != "Fashion" {
		t.Fatalf("import with the new name = %+v", result)
	}
	if result := importLamp("Beauty"); len(result.Products) != 0 {
		t.Fatalf("import into a removed category = %+v", result)
	}
	requireError(t, save(admin.Token, 1, second.Items[1:]), http.StatusConflict, "category_in_use")
	requireSuccess(t, save(admin.Token, 1, second.Items[:4]), http.StatusOK)
	if got := auditActions(t, server, admin.Token)["categories.changed"]; got != 2 {
		t.Fatalf("categories.changed audit entries = %d, want 2", got)
	}
}
