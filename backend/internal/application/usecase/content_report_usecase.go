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
	chats     domain.ChatRepository
	news      domain.ShopNewsRepository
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

// WithChats lets participants report chat messages.
func (u *ContentReportUsecase) WithChats(chats domain.ChatRepository) *ContentReportUsecase {
	u.chats = chats
	return u
}

// WithShopNews lets customers report what a shop sends its followers.
func (u *ContentReportUsecase) WithShopNews(news domain.ShopNewsRepository) *ContentReportUsecase {
	u.news = news
	return u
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
	case model.ReportTargetChatMessage:
		authorID, productID, err = u.chatMessageAuthor(ctx, reporterID, targetID)
		if err != nil {
			return nil, err
		}
	case model.ReportTargetShopNews:
		if u.news == nil {
			return nil, domain.ErrInvalidReport
		}
		news, err := u.news.FindByID(ctx, targetID)
		if err != nil {
			return nil, err
		}
		if news == nil || news.RemovedAt != nil {
			return nil, domain.ErrNotFound
		}
		authorID = news.SellerID
		if news.ProductID != nil {
			productID = *news.ProductID
		}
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

// chatMessageAuthor checks that the reporter takes part in the message's
// conversation (anyone else gets ErrNotFound, as for reading it) and returns
// its author and the product it was about, if any.
func (u *ContentReportUsecase) chatMessageAuthor(
	ctx context.Context,
	reporterID, messageID model.ID,
) (model.ID, model.ID, error) {
	if u.chats == nil {
		return "", "", domain.ErrInvalidReport
	}
	message, err := u.chats.FindMessage(ctx, messageID)
	if err != nil {
		return "", "", err
	}
	if message == nil || message.Removed {
		return "", "", domain.ErrNotFound
	}
	conversation, err := u.chats.FindConversation(ctx, message.ConversationID)
	if err != nil {
		return "", "", err
	}
	if conversation == nil || (conversation.CustomerID != reporterID && conversation.SellerID != reporterID) {
		return "", "", domain.ErrNotFound
	}
	var productID model.ID
	if message.ProductID != nil {
		productID = *message.ProductID
	}
	return message.SenderID, productID, nil
}
