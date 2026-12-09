package usecase

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ContentReportUsecase lets signed-in users report a review or a product
// question (with its answer) to the admins. Reported content stays visible
// until an admin removes it.
type ContentReportUsecase struct {
	reports   domain.ContentReportRepository
	reviews   domain.EngagementRepository
	questions domain.ProductQuestionRepository
	now       func() time.Time
}

func NewContentReportUsecase(
	reports domain.ContentReportRepository,
	reviews domain.EngagementRepository,
	questions domain.ProductQuestionRepository,
) *ContentReportUsecase {
	return &ContentReportUsecase{
		reports: reports, reviews: reviews, questions: questions,
		now: func() time.Time { return time.Now().UTC() },
	}
}

// Report stores one user's report of an item. Unknown items are
// ErrNotFound, the reporter's own items ErrOwnContent and a second report of
// the same item ErrAlreadyReported.
func (u *ContentReportUsecase) Report(
	ctx context.Context,
	reporterID model.ID,
	req model.ContentReportRequest,
) (*model.ContentReport, error) {
	req = req.Normalized()
	if !req.Valid() {
		return nil, domain.ErrInvalidReport
	}
	targetID, err := model.IDFromHex(req.TargetID)
	if err != nil {
		return nil, domain.ErrInvalidReport
	}
	var authorID, productID model.ID
	switch req.TargetType {
	case model.ReportTargetReview:
		review, err := u.reviews.FindReview(ctx, targetID)
		if err != nil {
			return nil, err
		}
		if review == nil {
			return nil, domain.ErrNotFound
		}
		authorID, productID = review.CustomerID, review.ProductID
	default:
		question, err := u.questions.FindByID(ctx, targetID)
		if err != nil {
			return nil, err
		}
		if question == nil {
			return nil, domain.ErrNotFound
		}
		authorID, productID = question.CustomerID, question.ProductID
	}
	if authorID == reporterID {
		return nil, domain.ErrOwnContent
	}
	report := &model.ContentReport{
		TargetType: req.TargetType, TargetID: targetID, ProductID: productID,
		ReporterID: reporterID, Reason: req.Reason, Note: req.Note,
		Status: model.ReportStatusOpen, CreatedAt: u.now(),
	}
	created, err := u.reports.Create(ctx, report)
	if err != nil {
		return nil, err
	}
	if !created {
		return nil, domain.ErrAlreadyReported
	}
	return report, nil
}
