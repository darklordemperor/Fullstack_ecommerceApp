//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestShopSections covers what a shop may arrange and what shoppers see of it.
func TestShopSections(t *testing.T) {
	const path = "/api/v1/seller/shop-sections"
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	mug := createProduct(t, server, seller.Token, validProduct("Section Mug", 90))
	bowl := createProduct(t, server, seller.Token, validProduct("Section Bowl", 120))
	gone := createProduct(t, server, seller.Token, validProduct("Section Plate", 150))
	public := "/api/v1/sellers/" + seller.User.ID.Hex() + "/sections"

	mine := func(response apiResponse) model.MyShopSections {
		t.Helper()
		requireSuccess(t, response, http.StatusOK)
		var sections model.MyShopSections
		decodeJSON(t, response.Data, &sections)
		return sections
	}
	shown := func() model.ShopSectionsView {
		t.Helper()
		response := server.request(t, http.MethodGet, public, "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var view model.ShopSectionsView
		decodeJSON(t, response.Data, &view)
		return view
	}
	if empty := mine(server.request(t, http.MethodGet, path, seller.Token, "", nil)); len(empty.Featured)+len(empty.Sections) != 0 {
		t.Fatalf("a new shop has %+v", empty)
	}
	body := model.ShopSections{
		Featured: []model.ID{bowl.ID, mug.ID, model.NewID()},
		Sections: []model.ShopSection{
			{Name: "ของขวัญ Gifts", ProductIDs: []model.ID{mug.ID, gone.ID}},
			{Name: "Only hidden", ProductIDs: []model.ID{bowl.ID}},
		},
	}
	requireError(t, server.request(t, http.MethodPut, path, customer.Token, "", body), http.StatusForbidden, "forbidden")
	requireError(t, server.request(t, http.MethodPut, path, seller.Token, "",
		model.ShopSections{Sections: []model.ShopSection{{Name: ""}}}), http.StatusBadRequest, "validation_error")
	saved := mine(server.request(t, http.MethodPut, path, seller.Token, "", body))
	if len(saved.Featured) != 2 || len(saved.Sections) != 2 || len(saved.Products) != 3 {
		t.Fatalf("saved = %+v", saved)
	}

	// A hidden product leaves the page and a deleted one the arrangement too.
	requireSuccess(t, server.request(t, http.MethodPut,
		"/api/v1/seller/products/"+bowl.ID.Hex()+"/hidden", seller.Token, "", nil), http.StatusOK)
	requireSuccess(t, server.request(t, http.MethodDelete,
		"/api/v1/products/"+gone.ID.Hex(), seller.Token, "", nil), http.StatusOK)
	view := shown()
	if len(view.Featured) != 1 || view.Featured[0].ID != mug.ID || len(view.Sections) != 1 ||
		view.Sections[0].Name != "ของขวัญ Gifts" || len(view.Sections[0].Products) != 1 {
		t.Fatalf("shoppers see %+v", view)
	}
	after := mine(server.request(t, http.MethodGet, path, seller.Token, "", nil))
	if len(after.Featured) != 2 || len(after.Sections[0].ProductIDs) != 1 || len(after.Products) != 2 {
		t.Fatalf("after hiding and deleting = %+v", after)
	}
	requireError(t, server.request(t, http.MethodGet,
		"/api/v1/sellers/"+model.NewID().Hex()+"/sections", "", "", nil), http.StatusNotFound, "not_found")
}
