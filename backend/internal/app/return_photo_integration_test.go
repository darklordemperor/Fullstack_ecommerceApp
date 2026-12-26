//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestReturnPhotosFromUploadToErasure(t *testing.T) {
	server, store, s3Config := newS3IntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	outsider := login(t, server, testCustomerEmail, testPassword)
	const email = "return.photographer@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	orderID := deliveredOrder(t, server, seller, customer, "return-photo", 150)
	created := server.request(t, http.MethodPost, "/api/v1/orders/"+orderID.Hex()+"/returns", customer.Token, "",
		map[string]any{"kind": "refund", "reason": "damaged"})
	requireSuccess(t, created, http.StatusCreated)
	var request model.ReturnRequest
	decodeJSON(t, created.Data, &request)
	path := "/api/v1/returns/" + request.ID.Hex()
	add := func(token string) apiResponse {
		return server.upload(t, path+"/photos", token, testPNG(t, 640, 480))
	}

	requireError(t, add(outsider.Token), http.StatusNotFound, "not_found")
	requireError(t, add(seller.Token), http.StatusNotFound, "not_found")
	for range model.ReturnMaxPhotos {
		added := add(customer.Token)
		requireSuccess(t, added, http.StatusOK)
		decodeJSON(t, added.Data, &request)
	}
	requireError(t, add(customer.Token), http.StatusConflict, "return_photos_full")
	if len(request.Photos) != model.ReturnMaxPhotos || request.Photos[0].URL == request.Photos[1].URL {
		t.Fatalf("photos = %+v, want three files of their own", request.Photos)
	}
	stored := func(url string) bool {
		t.Helper()
		_, _, err := store.Get(t.Context(), strings.TrimPrefix(url, s3Config.PublicBaseURL+"/"))
		return err == nil
	}
	for _, photo := range request.Photos {
		if !strings.HasPrefix(photo.URL, s3Config.PublicBaseURL+"/images/return/") ||
			!stored(photo.URL) || !stored(photo.ThumbnailURL) {
			t.Fatalf("photo %+v is not in the return folder", photo)
		}
	}

	for name, reader := range map[string]struct{ token, path string }{
		"shop":   {seller.Token, "/api/v1/seller/returns"},
		"admin":  {admin.Token, "/api/v1/admin/returns"},
		"export": {customer.Token, "/api/v1/users/me/export"},
	} {
		read := server.request(t, http.MethodGet, reader.path, reader.token, "", nil)
		if read.status != http.StatusOK || !strings.Contains(string(read.body), request.Photos[2].URL) {
			t.Errorf("%s does not see the photos: %d", name, read.status)
		}
	}

	requireSuccess(t, server.request(t, http.MethodPost, path+"/cancel", customer.Token, "", nil), http.StatusOK)
	requireError(t, add(customer.Token), http.StatusConflict, "return_state_changed")
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	if stored(request.Photos[0].URL) || stored(request.Photos[2].ThumbnailURL) {
		t.Fatal("the deleted account's return photo files are still stored")
	}
}
