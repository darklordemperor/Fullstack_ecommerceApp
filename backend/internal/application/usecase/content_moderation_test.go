package usecase

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type contentReportFake struct {
	reports []*model.ContentReport
}

func (f *contentReportFake) Create(_ context.Context, report *model.ContentReport) (bool, error) {
	for _, existing := range f.reports {
		if existing.TargetType == report.TargetType && existing.TargetID == report.TargetID &&
			existing.ReporterID == report.ReporterID {
			return false, nil
		}
	}
	report.ID = model.NewID()
	stored := *report
	f.reports = append(f.reports, &stored)
	return true, nil
}

func (f *contentReportFake) Queue(
	_ context.Context, filter model.ReportQueueFilter, page model.PageRequest,
) ([]model.ReportGroup, model.PageMeta, error) {
	groups := []model.ReportGroup{}
	index := map[model.ID]int{}
	for _, report := range f.reports {
		if report.Status != filter.Status || (filter.TargetType != "" && report.TargetType != filter.TargetType) {
			continue
		}
		i, ok := index[report.TargetID]
		if !ok {
			i = len(groups)
			index[report.TargetID] = i
			groups = append(groups, model.ReportGroup{
				TargetType: report.TargetType, TargetID: report.TargetID, ProductID: report.ProductID,
				Reasons: map[string]int64{}, Notes: []string{},
			})
		}
		groups[i].Count++
		groups[i].Reasons[report.Reason]++
		if report.Note != "" {
			groups[i].Notes = append(groups[i].Notes, report.Note)
		}
	}
	return groups, model.NewPageMeta(page, int64(len(groups))), nil
}

func (f *contentReportFake) Resolve(
	_ context.Context, targetType string, targetID model.ID, status string, admin model.ID, at time.Time,
) (int64, error) {
	var resolved int64
	for _, report := range f.reports {
		if report.TargetType == targetType && report.TargetID == targetID && report.Status == model.ReportStatusOpen {
			report.Status, report.ResolvedBy, report.ResolvedAt = status, admin, &at
			resolved++
		}
	}
	return resolved, nil
}

func (f *contentReportFake) ByReporter(_ context.Context, reporterID model.ID) ([]model.ContentReport, error) {
	reports := []model.ContentReport{}
	for _, report := range f.reports {
		if report.ReporterID == reporterID {
			reports = append(reports, *report)
		}
	}
	return reports, nil
}

type photoUsageFake map[string]bool

func (f photoUsageFake) ReviewPhotosInUse(context.Context, []string) (map[string]bool, error) {
	return f, nil
}

type photoFilesFake struct{ deleted []string }

func (f *photoFilesFake) DeleteReviewPhotos(_ context.Context, urls []string) {
	f.deleted = append(f.deleted, urls...)
}

func (f *photoFilesFake) DeletePrivatePhotos(_ context.Context, urls []string) {
	f.deleted = append(f.deleted, urls...)
}

type ratingProducts struct {
	checkoutProductRepo
	ratings map[model.ID]model.ReviewSummary
}

func (r *ratingProducts) UpdateRating(_ context.Context, id model.ID, summary model.ReviewSummary) error {
	r.ratings[id] = summary
	return nil
}

type moderationFixture struct {
	admin         *AdminUsecase
	reporting     *ContentReportUsecase
	reports       *contentReportFake
	reviews       *engagementFake
	questions     *productQuestionFake
	notifications *notificationFake
	audit         *adminOperationsFake
	products      *ratingProducts
	files         *photoFilesFake
	users         *adminUserRepository
	actor         model.AdminActor
	author        *model.User
	seller        *model.User
	product       model.ID
	review        model.ID
	question      model.ID
}

func newModerationFixture(t *testing.T, inUse photoUsageFake) *moderationFixture {
	t.Helper()
	f := &moderationFixture{
		reports: &contentReportFake{}, questions: newProductQuestionFake(),
		notifications: &notificationFake{}, audit: &adminOperationsFake{}, files: &photoFilesFake{},
		users: &adminUserRepository{},
	}
	adminUser := &model.User{Email: "admin@example.com", Role: []string{"admin"}}
	f.author = &model.User{Email: "author@example.com"}
	f.seller = &model.User{Email: "seller@example.com"}
	for _, user := range []*model.User{adminUser, f.author, f.seller} {
		if err := f.users.Create(context.Background(), user); err != nil {
			t.Fatal(err)
		}
	}
	f.actor = model.AdminActor{ID: adminUser.ID}
	f.product = model.NewID()
	f.products = &ratingProducts{
		checkoutProductRepo: checkoutProductRepo{products: map[model.ID]*model.Product{
			f.product: {ID: f.product, Name: "Desk Lamp"},
		}},
		ratings: map[model.ID]model.ReviewSummary{},
	}
	f.review = model.NewID()
	f.reviews = &engagementFake{review: &model.Review{
		ID: f.review, ProductID: f.product, CustomerID: f.author.ID, CustomerName: "Ada",
		Rating: 1, Title: "Bad", Body: "Call me on 081 234 5678 for a better deal",
		Photos: []model.ReviewPhoto{{URL: "https://cdn/images/review/a.jpg"}, {URL: "https://cdn/images/review/b.jpg"}},
	}}
	question := &model.ProductQuestion{
		ProductID: f.product, SellerID: f.seller.ID, CustomerID: f.author.ID,
		CustomerName: "Ada", Question: "Buy cheap lamps at my site instead?",
	}
	if err := f.questions.Create(context.Background(), question); err != nil {
		t.Fatal(err)
	}
	f.question = question.ID
	f.admin = NewAdminUsecase(f.users, f.products, nil).
		WithOperations(f.audit, nil).
		WithQuestions(f.questions).
		WithContentModeration(ContentModeration{
			Reports: f.reports, Reviews: f.reviews, Notifications: f.notifications,
			PhotoUsage: inUse, PhotoFiles: f.files,
		})
	f.reporting = NewContentReportUsecase(f.reports, f.reviews, f.questions)
	return f
}

func (f *moderationFixture) report(t *testing.T, reporter model.ID, targetType string, target model.ID, reason, note string) {
	t.Helper()
	if _, err := f.reporting.Report(context.Background(), reporter, model.ContentReportRequest{
		TargetType: targetType, TargetID: target.Hex(), Reason: reason, Note: note,
	}); err != nil {
		t.Fatalf("report: %v", err)
	}
}

func TestContentReportRequestValidation(t *testing.T) {
	valid := []model.ContentReportRequest{
		{TargetType: "review", Reason: "spam"},
		{TargetType: "question", Reason: "personal_info", Note: "  a phone number  "},
		{TargetType: "review", Reason: "other", Note: "Ten chars!"},
		{TargetType: "review", Reason: "offensive", Note: strings.Repeat("ก", model.ReportNoteMaxLength)},
	}
	for _, req := range valid {
		if !req.Valid() {
			t.Fatalf("%+v should be valid", req)
		}
	}
	invalid := []model.ContentReportRequest{
		{TargetType: "seller", Reason: "spam"},
		{TargetType: "review", Reason: "boring"},
		{TargetType: "review", Reason: "other", Note: "too short"},
		{TargetType: "review", Reason: "spam", Note: strings.Repeat("a", model.ReportNoteMaxLength+1)},
	}
	for _, req := range invalid {
		if req.Valid() {
			t.Fatalf("%+v should be invalid", req)
		}
	}
}

func TestReportingRefusesOwnContentDuplicatesAndUnknownItems(t *testing.T) {
	f := newModerationFixture(t, nil)
	ctx := context.Background()
	report := func(reporter model.ID, targetType, target string, reason string) error {
		_, err := f.reporting.Report(ctx, reporter, model.ContentReportRequest{
			TargetType: targetType, TargetID: target, Reason: reason,
		})
		return err
	}
	if err := report(f.author.ID, "review", f.review.Hex(), "spam"); !errors.Is(err, domain.ErrOwnContent) {
		t.Fatalf("own review: %v", err)
	}
	if err := report(f.author.ID, "question", f.question.Hex(), "spam"); !errors.Is(err, domain.ErrOwnContent) {
		t.Fatalf("own question: %v", err)
	}
	// A seller may report content on their own product.
	if err := report(f.seller.ID, "question", f.question.Hex(), "spam"); err != nil {
		t.Fatalf("seller report: %v", err)
	}
	if err := report(f.seller.ID, "question", f.question.Hex(), "offensive"); !errors.Is(err, domain.ErrAlreadyReported) {
		t.Fatalf("second report: %v", err)
	}
	if err := report(f.seller.ID, "review", model.NewID().Hex(), "spam"); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("unknown review: %v", err)
	}
	if err := report(f.seller.ID, "review", "not-an-id", "spam"); !errors.Is(err, domain.ErrInvalidReport) {
		t.Fatalf("bad id: %v", err)
	}
	stored := f.reports.reports[0]
	if stored.Status != model.ReportStatusOpen || stored.ProductID != f.product || stored.ReporterID != f.seller.ID {
		t.Fatalf("stored report = %+v", stored)
	}
}

func TestReportQueueShowsContentAndCounts(t *testing.T) {
	f := newModerationFixture(t, nil)
	other := model.NewID()
	f.report(t, f.seller.ID, "review", f.review, "personal_info", "Phone number in the text")
	f.report(t, other, "review", f.review, "spam", "")
	f.report(t, f.seller.ID, "question", f.question, "spam", "")

	rows, meta, err := f.admin.ReportQueue(context.Background(), model.ReportQueueFilter{}, model.PageRequest{Page: 1, Limit: 20})
	if err != nil {
		t.Fatal(err)
	}
	if meta.Total != 2 || len(rows) != 2 {
		t.Fatalf("rows = %+v", rows)
	}
	review := rows[0]
	if review.TargetType != "review" || review.ReportCount != 2 || review.ProductName != "Desk Lamp" ||
		review.AuthorName != "Ada" || review.Title != "Bad" || review.Rating != 1 || len(review.Photos) != 2 ||
		review.Reasons["spam"] != 1 || review.Reasons["personal_info"] != 1 || review.Status != "open" ||
		len(review.Notes) != 1 {
		t.Fatalf("review row = %+v", review)
	}
	if rows[1].Text != "Buy cheap lamps at my site instead?" || rows[1].Photos == nil {
		t.Fatalf("question row = %+v", rows[1])
	}

	// A removed item still lists its reports, marked missing.
	f.reviews.review = nil
	rows, _, err = f.admin.ReportQueue(context.Background(), model.ReportQueueFilter{TargetType: "review"}, model.PageRequest{Page: 1, Limit: 20})
	if err != nil || len(rows) != 1 || !rows[0].ContentMissing || rows[0].Text != "" {
		t.Fatalf("missing row = %+v, %v", rows, err)
	}
	for _, filter := range []model.ReportQueueFilter{{Status: "closed"}, {TargetType: "seller"}} {
		if _, _, err := f.admin.ReportQueue(context.Background(), filter, model.PageRequest{Page: 1, Limit: 20}); !errors.Is(err, domain.ErrInvalidAdminQuery) {
			t.Fatalf("%+v: %v", filter, err)
		}
	}
}

func TestDismissReportsKeepsContentAndIsAudited(t *testing.T) {
	f := newModerationFixture(t, nil)
	f.report(t, f.seller.ID, "review", f.review, "spam", "")
	if err := f.admin.DismissReportsAs(context.Background(), f.actor, "review", f.review); err != nil {
		t.Fatal(err)
	}
	if f.reports.reports[0].Status != model.ReportStatusDismissed || f.reviews.review == nil {
		t.Fatalf("report = %+v", f.reports.reports[0])
	}
	if len(f.audit.audits) != 1 || f.audit.audits[0].Action != "content_report.dismissed" {
		t.Fatalf("audits = %+v", f.audit.audits)
	}
	if len(f.notifications.created) != 0 {
		t.Fatal("dismissing must not notify anyone")
	}
	// Nothing open any more.
	if err := f.admin.DismissReportsAs(context.Background(), f.actor, "review", f.review); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("second dismiss: %v", err)
	}
}

func TestRemoveReviewUpdatesRatingNotifiesAndCleansUnusedPhotos(t *testing.T) {
	// b.jpg is also shown by another review, so only a.jpg is deleted.
	f := newModerationFixture(t, photoUsageFake{"https://cdn/images/review/b.jpg": true})
	f.report(t, f.seller.ID, "review", f.review, "personal_info", "")
	if err := f.admin.RemoveReviewAs(context.Background(), f.actor, f.review, "bogus"); !errors.Is(err, domain.ErrInvalidReport) {
		t.Fatalf("bad reason: %v", err)
	}
	if err := f.admin.RemoveReviewAs(context.Background(), f.actor, f.review, "personal_info"); err != nil {
		t.Fatal(err)
	}
	if f.reviews.review != nil {
		t.Fatal("review not deleted")
	}
	if summary, ok := f.products.ratings[f.product]; !ok || summary.Count != 0 {
		t.Fatalf("rating = %+v, %v", summary, ok)
	}
	if f.reports.reports[0].Status != model.ReportStatusActioned {
		t.Fatalf("report = %+v", f.reports.reports[0])
	}
	if len(f.notifications.created) != 1 {
		t.Fatalf("notifications = %+v", f.notifications.created)
	}
	note := f.notifications.created[0]
	if note.UserID != f.author.ID || note.Type != model.NotificationTypeContentRemoved ||
		note.Title != "Your review was removed" || !strings.Contains(note.Body, `"Desk Lamp"`) ||
		!strings.Contains(note.Body, "personal information") || note.Data["reason"] != "personal_info" ||
		note.Data["product_id"] != f.product.Hex() || note.Data["target_type"] != "review" ||
		note.Data["removed"] != model.RemovedReview {
		t.Fatalf("notification = %+v", note)
	}
	if model.PushCategory(note.Type) != "" {
		t.Fatal("content_removed must never be pushed")
	}
	if len(f.audit.audits) != 1 || f.audit.audits[0].Action != "review.deleted" || f.audit.audits[0].Metadata["reason"] != "personal_info" {
		t.Fatalf("audits = %+v", f.audit.audits)
	}
	if len(f.files.deleted) != 1 || f.files.deleted[0] != "https://cdn/images/review/a.jpg" {
		t.Fatalf("deleted files = %v", f.files.deleted)
	}
	if err := f.admin.RemoveReviewAs(context.Background(), f.actor, f.review, ""); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("second removal: %v", err)
	}
}

func TestRemoveReviewPhotoKeepsTheReview(t *testing.T) {
	f := newModerationFixture(t, photoUsageFake{})
	if err := f.admin.RemoveReviewPhotoAs(context.Background(), f.actor, f.review, "https://cdn/images/review/zzz.jpg", ""); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("unknown photo: %v", err)
	}
	if err := f.admin.RemoveReviewPhotoAs(context.Background(), f.actor, f.review, "https://cdn/images/review/a.jpg", ""); err != nil {
		t.Fatal(err)
	}
	if f.reviews.review == nil || len(f.reviews.review.Photos) != 1 || f.reviews.review.Photos[0].URL != "https://cdn/images/review/b.jpg" {
		t.Fatalf("review = %+v", f.reviews.review)
	}
	if len(f.notifications.created) != 1 || f.notifications.created[0].Title != "A photo was removed from your review" ||
		f.notifications.created[0].Data["reason"] != "other" || f.notifications.created[0].Data["removed"] != model.RemovedReviewPhoto {
		t.Fatalf("notifications = %+v", f.notifications.created)
	}
	if len(f.files.deleted) != 1 || f.audit.audits[0].Action != "review.photo_removed" {
		t.Fatalf("files %v audits %+v", f.files.deleted, f.audit.audits)
	}
}

func TestDeleteQuestionClosesReportsAndSkipsDeletedAuthors(t *testing.T) {
	f := newModerationFixture(t, nil)
	f.report(t, f.seller.ID, "question", f.question, "spam", "")
	deletedAt := time.Now()
	f.author.DeletedAt = &deletedAt
	if err := f.admin.DeleteQuestionAs(context.Background(), f.actor, f.question, "spam"); err != nil {
		t.Fatal(err)
	}
	if f.reports.reports[0].Status != model.ReportStatusActioned {
		t.Fatalf("report = %+v", f.reports.reports[0])
	}
	if len(f.notifications.created) != 0 {
		t.Fatal("a deleted account must not be notified")
	}
	if f.audit.audits[0].Metadata["reason"] != "spam" {
		t.Fatalf("audit = %+v", f.audit.audits[0])
	}
}
