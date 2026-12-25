//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestReviewVotes counts one vote per customer, refuses the author and the
// shop, orders by votes, and forgets votes with the account or the review.
func TestReviewVotes(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	author := login(t, server, testCustomerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Voted lamp", 100))
	path := "/api/v1/products/" + product.ID.Hex() + "/reviews"
	registerCustomer(t, server, "second-reviewer@example.com")
	second := login(t, server, "second-reviewer@example.com", testPassword)
	review := func(customer sessionData, key, title string) {
		t.Helper()
		deliverProduct(t, server, seller, customer, product, key)
		requireSuccess(t, server.request(t, http.MethodPut, path, customer.Token, "",
			map[string]any{"rating": 4, "title": title, "body": "Nice, but not very bright."}), http.StatusOK)
	}
	review(author, "vote-one", "The older review")
	review(second, "vote-two", "The newer review")
	list := func(sort string) []model.Review {
		t.Helper()
		response := server.request(t, http.MethodGet, path+"?sort="+sort, "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ReviewPage
		decodeJSON(t, response.Data, &page)
		if len(page.Items) != 2 {
			t.Fatalf("reviews = %+v", page.Items)
		}
		return page.Items
	}
	requireError(t, server.request(t, http.MethodGet, path+"?sort=best", "", "", nil), http.StatusBadRequest, "validation_error")
	older := list("newest")[1]
	filtered := func(filter string, want int) model.ReviewPage {
		t.Helper()
		response := server.request(t, http.MethodGet, path+"?"+filter, "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ReviewPage
		decodeJSON(t, response.Data, &page)
		if len(page.Items) != want || page.Meta.Total != int64(want) || page.Summary.Count != 2 {
			t.Fatalf("%s = %+v", filter, page)
		}
		return page
	}
	if summary := filtered("rating=4", 2).Summary; summary.Stars["4"] != 2 || summary.Stars["1"] != 0 || summary.WithPhotos != 0 {
		t.Fatalf("summary = %+v", summary)
	}
	filtered("rating=1", 0)
	filtered("photos=true", 0)
	for _, bad := range []string{"rating=6", "rating=good", "photos=maybe"} {
		requireError(t, server.request(t, http.MethodGet, path+"?"+bad, "", "", nil), http.StatusBadRequest, "validation_error")
	}
	helpful := "/api/v1/reviews/" + older.ID.Hex() + "/helpful"
	registerCustomer(t, server, "voter@example.com")
	voter := login(t, server, "voter@example.com", testPassword)
	vote := func(method, token string) {
		t.Helper()
		requireSuccess(t, server.request(t, method, helpful, token, "", nil), http.StatusOK)
	}
	requireError(t, server.request(t, http.MethodPut, helpful, author.Token, "", nil), http.StatusForbidden, "own_review_vote")
	requireError(t, server.request(t, http.MethodPut, helpful, seller.Token, "", nil), http.StatusForbidden, "own_review_vote")
	requireError(t, server.request(t, http.MethodPut, "/api/v1/reviews/"+product.ID.Hex()+"/helpful", voter.Token, "", nil),
		http.StatusNotFound, "not_found")

	vote(http.MethodPut, voter.Token)
	vote(http.MethodPut, voter.Token)
	vote(http.MethodPut, second.Token)
	if top := list("helpful")[0]; top.ID != older.ID || top.HelpfulCount != 2 {
		t.Fatalf("most helpful = %+v", top)
	}
	if top := list("newest")[0]; top.ID == older.ID {
		t.Fatal("votes must not change the newest-first order")
	}
	vote(http.MethodDelete, second.Token)
	vote(http.MethodDelete, second.Token)
	mine := func(token string) string {
		t.Helper()
		response := server.request(t, http.MethodGet, path+"/helpful", token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		return string(response.Data)
	}
	if got := mine(voter.Token); !strings.Contains(got, older.ID.Hex()) {
		t.Fatalf("voter's votes = %s", got)
	}
	if got := mine(second.Token); got != "[]" {
		t.Fatalf("votes after withdrawing = %s", got)
	}

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", voter.Token, "", nil)
	requireSuccess(t, export, http.StatusOK)
	var data model.PersonalDataExport
	decodeJSON(t, export.Data, &data)
	if len(data.ReviewVotes) != 1 || data.ReviewVotes[0].ReviewID != older.ID {
		t.Fatalf("exported votes = %+v", data.ReviewVotes)
	}
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", voter.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	if top := list("helpful")[1]; top.ID != older.ID || top.HelpfulCount != 0 {
		t.Fatalf("after the voter left: %+v", top)
	}

	vote(http.MethodPut, second.Token)
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/admin/reviews/"+older.ID.Hex()+"?reason=spam", admin.Token, "", nil), http.StatusOK)
	left, err := server.database.Collection("review_votes").CountDocuments(t.Context(), map[string]any{})
	if err != nil || left != 0 {
		t.Fatalf("%d votes left on a removed review, %v", left, err)
	}
}
