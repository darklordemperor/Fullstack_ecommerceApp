//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"

	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestSupportPhotosFromUploadToErasure(t *testing.T) {
	server, store, s3Config := newS3IntegrationServer(t)
	admin := login(t, server, testAdminEmail, testPassword)
	outsider := login(t, server, testCustomerEmail, testPassword)
	const email = "support.photographer@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	created := server.request(t, http.MethodPost, "/api/v1/support/tickets", customer.Token, "", map[string]any{
		"subject": "Broken lamp", "category": "order", "message": "It arrived in pieces.",
	})
	requireSuccess(t, created, http.StatusCreated)
	var ticket model.SupportTicket
	decodeJSON(t, created.Data, &ticket)
	path := "/api/v1/support/tickets/" + ticket.ID.Hex() + "/photos"
	send := func(token string) apiResponse { return server.upload(t, path, token, testPNG(t, 640, 480)) }

	requireError(t, send(outsider.Token), http.StatusForbidden, "forbidden")
	requireSuccess(t, send(customer.Token), http.StatusOK)

	mine := server.request(t, http.MethodGet, "/api/v1/support/tickets", customer.Token, "", nil)
	requireSuccess(t, mine, http.StatusOK)
	var tickets []model.SupportTicket
	decodeJSON(t, mine.Data, &tickets)
	last := tickets[0].Messages[len(tickets[0].Messages)-1]
	if last.Photo == nil || last.AuthorRole != "customer" ||
		!strings.HasPrefix(last.Photo.URL, s3Config.PublicBaseURL+"/images/support/") {
		t.Fatalf("message = %+v, want a photo in the support folder", last)
	}
	for name, reader := range map[string]struct{ token, path string }{
		"admin":  {admin.Token, "/api/v1/admin/support/tickets"},
		"export": {customer.Token, "/api/v1/users/me/export"},
	} {
		read := server.request(t, http.MethodGet, reader.path, reader.token, "", nil)
		if read.status != http.StatusOK || !strings.Contains(string(read.body), last.Photo.URL) {
			t.Errorf("%s does not see the photo: %d", name, read.status)
		}
	}

	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/admin/support/tickets/"+ticket.ID.Hex()+"/status",
		admin.Token, "", map[string]any{"status": "closed", "priority": "normal"}), http.StatusOK)
	if refused := send(customer.Token); refused.status != http.StatusBadRequest {
		t.Fatalf("photo in a closed ticket: %d, want 400", refused.status)
	}

	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	if _, _, err := store.Get(t.Context(), strings.TrimPrefix(last.Photo.URL, s3Config.PublicBaseURL+"/")); err == nil {
		t.Fatal("the deleted account's support photo is still stored")
	}
	left, err := server.database.Collection("support_tickets").CountDocuments(t.Context(), bson.M{"_id": ticket.ID})
	if err != nil || left != 0 {
		t.Fatalf("support tickets left after deletion: %d, %v", left, err)
	}
}
