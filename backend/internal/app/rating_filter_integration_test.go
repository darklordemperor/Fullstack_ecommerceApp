//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// The rating filter works the same in the catalog and in a shop, together with
// a search, and leaves out products nobody rated.
func TestCatalogRatingFilter(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	ratings := map[string]float64{"Rating Lamp Good": 4, "Rating Lamp Best": 4.8, "Rating Lamp Fair": 3.9}
	var sellerID string
	for name, rating := range ratings {
		product := createProduct(t, server, seller.Token, validProduct(name, 100))
		sellerID = product.SellerID.Hex()
		if _, err := server.database.Collection("products").UpdateOne(t.Context(),
			bson.M{"name": name}, bson.M{"$set": bson.M{"rating_average": rating, "rating_count": 1}}); err != nil {
			t.Fatal(err)
		}
	}
	createProduct(t, server, seller.Token, validProduct("Rating Lamp Unrated", 100))

	for path, want := range map[string]int64{
		"/api/v1/products?search=lamp&sort=relevance":                           4,
		"/api/v1/products?search=lamp&sort=relevance&min_rating=4":              2,
		"/api/v1/products?min_rating=5":                                         0,
		"/api/v1/sellers/" + sellerID + "/products?min_rating=4&sort=price_asc": 2,
		"/api/v1/sellers/" + sellerID + "/products":                             4,
	} {
		response := server.request(t, http.MethodGet, path, "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ProductPage
		decodeJSON(t, response.Data, &page)
		if page.Meta.Total != want {
			t.Errorf("%s listed %d products, want %d", path, page.Meta.Total, want)
		}
	}
	for _, invalid := range []string{"0", "6", "4.5", "many"} {
		for _, path := range []string{"/api/v1/products", "/api/v1/sellers/" + sellerID + "/products"} {
			response := server.request(t, http.MethodGet, path+"?min_rating="+invalid, "", "", nil)
			requireError(t, response, http.StatusBadRequest, "validation_error")
		}
	}
}
