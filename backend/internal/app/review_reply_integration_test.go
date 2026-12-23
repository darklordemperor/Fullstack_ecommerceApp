//go:build integration

package app_test

import (
	"net/http"
	"testing"

	"ecommerce/backend/internal/adapter/mongodb/db"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestReviewReplies has a shop reply to a review, correct it, and an admin
// remove it while the review stays.
func TestReviewReplies(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Replied lamp", 100))
	deliverProduct(t, server, seller, customer, product, "reply")
	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+product.ID.Hex()+"/reviews", customer.Token, "",
		map[string]any{"rating": 3, "title": "Too dim", "body": "Nice, but not very bright."}), http.StatusOK)

	inbox := func(status string) []model.SellerReviewView {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/seller/reviews?status="+status, seller.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var reviews []model.SellerReviewView
		decodeJSON(t, response.Data, &reviews)
		return reviews
	}
	waiting := inbox("unreplied")
	if len(waiting) != 1 || waiting[0].ProductName != "Replied lamp" {
		t.Fatalf("unreplied = %+v", waiting)
	}
	path := "/api/v1/seller/reviews/" + waiting[0].ID.Hex() + "/reply"
	reply := func(text string) {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodPut, path, seller.Token, "", map[string]any{"reply": text}), http.StatusOK)
	}
	requireError(t, server.request(t, http.MethodPut, path, seller.Token, "", map[string]any{"reply": " x "}),
		http.StatusBadRequest, "invalid_review_reply")
	requireError(t, server.request(t, http.MethodPut, path, customer.Token, "", map[string]any{"reply": "Not my shop"}),
		http.StatusForbidden, "forbidden")
	reply("Try the 9 watt bulb.")
	reply("Try the 9 watt bulb, we send you one.")
	if got := countNotifications(t, server, customer.Token, model.NotificationTypeReviewReply); got != 1 {
		t.Fatalf("%d notifications, want one for the first reply only", got)
	}
	if len(inbox("unreplied")) != 0 || len(inbox("all")) != 1 {
		t.Fatal("a replied review must leave the unreplied list and stay in the full one")
	}

	public := func() model.Review {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex()+"/reviews", "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ReviewPage
		decodeJSON(t, response.Data, &page)
		if len(page.Items) != 1 {
			t.Fatalf("reviews = %+v", page.Items)
		}
		return page.Items[0]
	}
	if got := public(); got.SellerReply != "Try the 9 watt bulb, we send you one." || got.SellerRepliedAt == nil {
		t.Fatalf("public review = %+v", got)
	}

	adminPath := "/api/v1/admin/reviews/" + waiting[0].ID.Hex() + "/reply"
	requireSuccess(t, server.request(t, http.MethodDelete, adminPath+"?reason=spam", admin.Token, "", nil), http.StatusOK)
	requireError(t, server.request(t, http.MethodDelete, adminPath, admin.Token, "", nil), http.StatusNotFound, "not_found")
	if got := public(); got.SellerReply != "" || got.SellerRepliedAt != nil || got.Title != "Too dim" {
		t.Fatalf("after the admin removed the reply: %+v", got)
	}
	if got := countNotifications(t, server, seller.Token, model.NotificationTypeContentRemoved); got != 1 {
		t.Fatalf("the seller got %d removal notices", got)
	}

	// Reviews written before migration v35 get their seller from the product.
	ctx := t.Context()
	if _, err := server.database.Collection("reviews").UpdateMany(ctx, bson.M{}, bson.M{"$unset": bson.M{"seller_id": ""}}); err != nil {
		t.Fatal(err)
	}
	if _, err := server.database.Collection("schema_migrations").DeleteMany(ctx, bson.M{"_id": 35}); err != nil {
		t.Fatal(err)
	}
	if err := db.RunMigrations(ctx, server.database); err != nil {
		t.Fatal(err)
	}
	if len(inbox("unreplied")) != 1 {
		t.Fatal("the migration did not give the old review its seller")
	}
	reply("Hello again.")
	requireSuccess(t, server.request(t, http.MethodDelete, path, seller.Token, "", nil), http.StatusOK)
	if got := public(); got.SellerReply != "" {
		t.Fatalf("the seller took the reply back: %+v", got)
	}
}
