//go:build integration

package app_test

import (
	"fmt"
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestReviewPhotosFromUploadToErasure(t *testing.T) {
	server, store, s3Config := newS3IntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	registerCustomer(t, server, "photo.reviewer@example.com")
	customer := login(t, server, "photo.reviewer@example.com", testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Photo mug", 250))
	photosPath := "/api/v1/products/" + product.ID.Hex() + "/reviews/photos"

	early := server.upload(t, photosPath, customer.Token, testPNG(t, 640, 480))
	if early.status != http.StatusForbidden {
		t.Fatalf("upload before delivery: %d %s", early.status, early.body)
	}

	deliverProduct(t, server, seller, customer, product, "review-photo")
	urls := make([]string, 0, 4)
	for i := range 4 {
		response := server.upload(t, photosPath, customer.Token, testPNG(t, 640+i, 480))
		requireSuccess(t, response, http.StatusCreated)
		var uploaded model.UploadedImage
		decodeJSON(t, response.Data, &uploaded)
		if !strings.HasPrefix(uploaded.URL, s3Config.PublicBaseURL+"/images/review/") {
			t.Fatalf("expected a review photo in the bucket, got %+v", uploaded)
		}
		urls = append(urls, uploaded.URL)
	}

	reviewPath := "/api/v1/products/" + product.ID.Hex() + "/reviews"
	review := func(photos []string) apiResponse {
		return server.request(t, http.MethodPut, reviewPath, customer.Token, "", map[string]any{
			"rating": 5, "title": "Lovely mug", "body": "Holds a lot of coffee.", "photos": photos,
		})
	}
	for name, photos := range map[string][]string{
		"four photos":   urls,
		"foreign URL":   {"https://example.test/images/review/0123456789abcdef0123456789abcdef.jpg"},
		"thumbnail URL": {model.ThumbnailURLFor(urls[0])},
	} {
		if response := review(photos); response.status != http.StatusBadRequest || response.Code != "invalid_review_photo" {
			t.Fatalf("%s: %d %s", name, response.status, response.body)
		}
	}
	requireSuccess(t, review(urls[:3]), http.StatusOK)

	reviews := func() []model.Review {
		response := server.request(t, http.MethodGet, reviewPath, "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ReviewPage
		decodeJSON(t, response.Data, &page)
		return page.Items
	}
	filtered := server.request(t, http.MethodGet, reviewPath+"?photos=true", "", "", nil)
	requireSuccess(t, filtered, http.StatusOK)
	var withPhotos model.ReviewPage
	decodeJSON(t, filtered.Data, &withPhotos)
	if len(withPhotos.Items) != 1 || withPhotos.Summary.WithPhotos != 1 {
		t.Fatalf("reviews with photos = %+v", withPhotos)
	}
	listed := reviews()
	if len(listed) != 1 || len(listed[0].Photos) != 3 ||
		listed[0].Photos[0].URL != urls[0] || listed[0].Photos[0].ThumbnailURL != model.ThumbnailURLFor(urls[0]) {
		t.Fatalf("public reviews = %+v", listed)
	}

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
	requireSuccess(t, export, http.StatusOK)
	if !strings.Contains(string(export.Data), urls[2]) || !strings.Contains(string(export.Data), fmt.Sprintf(`"format_version":%d`, model.DataExportFormatVersion)) {
		t.Fatalf("export lacks the review photos: %s", export.Data)
	}

	// Editing the review replaces its photos.
	requireSuccess(t, review(urls[:2]), http.StatusOK)
	if listed := reviews(); len(listed[0].Photos) != 2 {
		t.Fatalf("after edit = %+v", listed[0].Photos)
	}

	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	listed = reviews()
	if len(listed) != 1 || len(listed[0].Photos) != 0 || listed[0].CustomerName != "Deleted user" ||
		listed[0].Body != "Holds a lot of coffee." {
		t.Fatalf("after erasure = %+v", listed)
	}
	for _, url := range urls[:2] {
		for _, reference := range []string{url, model.ThumbnailURLFor(url)} {
			key := strings.TrimPrefix(reference, s3Config.PublicBaseURL+"/")
			if _, _, err := store.Get(t.Context(), key); err == nil {
				t.Fatalf("object %s should be deleted with the account", key)
			}
		}
	}
}
