//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"sync"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

// TestContentReportsFromReportToRemoval reports a review and a question,
// works the admin queue (photo removal, dismissal, review removal) and checks
// ratings, stored photos, author notifications, export and erasure.
func TestContentReportsFromReportToRemoval(t *testing.T) {
	server, store, s3Config := newS3IntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	reporter := login(t, server, testCustomerEmail, testPassword)
	registerCustomer(t, server, "reported.author@example.com")
	author := login(t, server, "reported.author@example.com", testPassword)

	product := createProduct(t, server, seller.Token, validProduct("Reported lamp", 300))
	deliverProduct(t, server, seller, author, product, "content-report")
	urls := make([]string, 0, 2)
	for i := range 2 {
		response := server.upload(t, "/api/v1/products/"+product.ID.Hex()+"/reviews/photos", author.Token, testPNG(t, 500+i, 400))
		requireSuccess(t, response, http.StatusCreated)
		var uploaded model.UploadedImage
		decodeJSON(t, response.Data, &uploaded)
		urls = append(urls, uploaded.URL)
	}
	reviewPath := "/api/v1/products/" + product.ID.Hex() + "/reviews"
	requireSuccess(t, server.request(t, http.MethodPut, reviewPath, author.Token, "", map[string]any{
		"rating": 1, "title": "Call me", "body": "Phone 081 234 5678 for a cheaper lamp.", "photos": urls,
	}), http.StatusOK)
	reviews := func() []model.Review {
		response := server.request(t, http.MethodGet, reviewPath, "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var page model.ReviewPage
		decodeJSON(t, response.Data, &page)
		return page.Items
	}
	reviewID := reviews()[0].ID
	asked := server.request(t, http.MethodPost, "/api/v1/products/"+product.ID.Hex()+"/questions", author.Token, "",
		map[string]any{"question": "Visit my site for cheaper lamps, okay?"})
	requireSuccess(t, asked, http.StatusCreated)
	var question model.ProductQuestion
	decodeJSON(t, asked.Data, &question)

	report := func(token, targetType string, target model.ID, reason, note string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/reports", token, "", map[string]any{
			"target_type": targetType, "target_id": target.Hex(), "reason": reason, "note": note,
		})
	}
	created := report(reporter.Token, "review", reviewID, "spam", "")
	requireSuccess(t, created, http.StatusCreated)
	var stored model.ContentReport
	decodeJSON(t, created.Data, &stored)
	if stored.Status != "open" || stored.ProductID != product.ID || stored.TargetID != reviewID {
		t.Fatalf("stored report = %+v", stored)
	}
	requireError(t, report(reporter.Token, "review", reviewID, "offensive", ""), http.StatusConflict, "already_reported")
	requireError(t, report(author.Token, "review", reviewID, "spam", ""), http.StatusForbidden, "own_content")
	requireError(t, report(reporter.Token, "review", reviewID, "other", "short"), http.StatusBadRequest, "invalid_report")
	requireError(t, report(reporter.Token, "review", model.NewID(), "spam", ""), http.StatusNotFound, "not_found")
	if response := report("", "review", reviewID, "spam", ""); response.status != http.StatusUnauthorized {
		t.Fatalf("anonymous report: %d", response.status)
	}
	requireSuccess(t, report(seller.Token, "review", reviewID, "personal_info", "A phone number in the review"), http.StatusCreated)

	// Two reports of one question at once: the unique index keeps one.
	statuses := make([]int, 2)
	var wait sync.WaitGroup
	for i := range statuses {
		wait.Add(1)
		go func(i int) {
			defer wait.Done()
			response, err := server.concurrentRequest(t.Context(), http.MethodPost, "/api/v1/reports", seller.Token, "",
				map[string]any{"target_type": "question", "target_id": question.ID.Hex(), "reason": "off_topic"})
			if err != nil {
				t.Errorf("concurrent report: %v", err)
				return
			}
			statuses[i] = response.status
		}(i)
	}
	wait.Wait()
	oneCreatedOneConflict := (statuses[0] == 201 && statuses[1] == 409) || (statuses[0] == 409 && statuses[1] == 201)
	if !oneCreatedOneConflict {
		t.Fatalf("concurrent reports answered %v, want one 201 and one 409", statuses)
	}

	queue := func(query string) []model.ReportedContent {
		response := server.request(t, http.MethodGet, "/api/v1/admin/reports"+query, admin.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var rows []model.ReportedContent
		decodeJSON(t, response.Data, &rows)
		return rows
	}
	open := queue("")
	if len(open) != 2 || open[0].TargetID != reviewID || open[0].ReportCount != 2 ||
		open[0].Reasons["spam"] != 1 || open[0].Reasons["personal_info"] != 1 ||
		open[0].ProductName != "Reported lamp" || open[0].AuthorName == "" || len(open[0].Photos) != 2 ||
		len(open[0].Notes) != 1 || open[1].TargetID != question.ID || open[1].Text != question.Question {
		t.Fatalf("open queue = %+v", open)
	}
	if rows := queue("?type=question"); len(rows) != 1 {
		t.Fatalf("question queue = %+v", rows)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/admin/reports", reporter.Token, "", nil), http.StatusForbidden, "forbidden")

	// Remove one photo: the review stays with the other one.
	photoPath := "/api/v1/admin/reviews/" + reviewID.Hex() + "/photos?reason=personal_info&url=" + urls[0]
	requireSuccess(t, server.request(t, http.MethodDelete, photoPath, admin.Token, "", nil), http.StatusOK)
	if listed := reviews(); len(listed) != 1 || len(listed[0].Photos) != 1 || listed[0].Photos[0].URL != urls[1] {
		t.Fatalf("after photo removal = %+v", listed)
	}
	objectGone := func(url string) bool {
		_, _, err := store.Get(t.Context(), strings.TrimPrefix(url, s3Config.PublicBaseURL+"/"))
		return err != nil
	}
	if !objectGone(urls[0]) || !objectGone(model.ThumbnailURLFor(urls[0])) || objectGone(urls[1]) {
		t.Fatal("only the removed photo's files should be deleted")
	}

	// Dismiss the question's reports: it stays public.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/admin/reports/question/"+question.ID.Hex()+"/dismiss",
		admin.Token, "", nil), http.StatusOK)
	requireError(t, server.request(t, http.MethodPost, "/api/v1/admin/reports/question/"+question.ID.Hex()+"/dismiss",
		admin.Token, "", nil), http.StatusNotFound, "not_found")
	if rows := queue("?status=dismissed"); len(rows) != 1 || rows[0].TargetID != question.ID {
		t.Fatalf("dismissed queue = %+v", rows)
	}
	if rows := queue("?status=actioned"); len(rows) != 1 || rows[0].TargetID != reviewID {
		t.Fatalf("actioned after photo removal = %+v", rows)
	}

	// A new report reopens the review; removing it updates the rating.
	other := registerCustomer(t, server, "second.reporter@example.com")
	second := login(t, server, other.Email, testPassword)
	requireSuccess(t, report(second.Token, "review", reviewID, "offensive", ""), http.StatusCreated)
	requireError(t, server.request(t, http.MethodDelete, "/api/v1/admin/reviews/"+reviewID.Hex()+"?reason=bogus",
		admin.Token, "", nil), http.StatusBadRequest, "invalid_report")
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/admin/reviews/"+reviewID.Hex()+"?reason=offensive",
		admin.Token, "", nil), http.StatusOK)
	if listed := reviews(); len(listed) != 0 {
		t.Fatalf("review still listed: %+v", listed)
	}
	detail := server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex(), "", "", nil)
	requireSuccess(t, detail, http.StatusOK)
	var shown model.Product
	decodeJSON(t, detail.Data, &shown)
	if shown.RatingCount != 0 || shown.RatingAverage != 0 {
		t.Fatalf("rating after removal = %v (%d)", shown.RatingAverage, shown.RatingCount)
	}
	if !objectGone(urls[1]) {
		t.Fatal("the last photo file should be deleted with the review")
	}
	if rows := queue("?status=actioned&type=review"); len(rows) != 1 || !rows[0].ContentMissing || rows[0].ReportCount != 3 {
		t.Fatalf("actioned review row = %+v", rows)
	}

	// The question goes too, with the asker told why.
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/admin/questions/"+question.ID.Hex()+"?reason=spam",
		admin.Token, "", nil), http.StatusOK)

	notifications := server.request(t, http.MethodGet, "/api/v1/notifications", author.Token, "", nil)
	requireSuccess(t, notifications, http.StatusOK)
	var page model.NotificationPage
	decodeJSON(t, notifications.Data, &page)
	removed := map[string]string{}
	for _, item := range page.Items {
		if item.Type == model.NotificationTypeContentRemoved {
			removed[item.Title] = item.Data["reason"]
			if item.Data["product_id"] != product.ID.Hex() || !strings.Contains(item.Body, "Reported lamp") {
				t.Fatalf("notification = %+v", item)
			}
		}
	}
	if len(removed) != 3 || removed["Your review was removed"] != "offensive" ||
		removed["A photo was removed from your review"] != "personal_info" || removed["Your question was removed"] != "spam" {
		t.Fatalf("content_removed notifications = %+v", removed)
	}

	// Reports are the reporter's personal data: exported, then erased.
	exported := server.request(t, http.MethodGet, "/api/v1/users/me/export", second.Token, "", nil)
	requireSuccess(t, exported, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, exported.Data, &export)
	if export.FormatVersion != model.DataExportFormatVersion || len(export.ContentReports) != 1 ||
		export.ContentReports[0].Reason != "offensive" || export.ContentReports[0].Status != "actioned" {
		t.Fatalf("export reports = %+v", export.ContentReports)
	}
	requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/users/me", second.Token, "",
		map[string]any{"password": testPassword}), http.StatusOK)
	left, err := server.database.Collection("content_reports").CountDocuments(t.Context(), map[string]any{"reporter_id": other.ID})
	if err != nil || left != 0 {
		t.Fatalf("erased reporter still has %d reports (%v)", left, err)
	}
}
