package usecase

import (
	"context"
	"log/slog"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ReviewReplyUsecase lets a seller answer reviews of their own products, once
// per review and in public. A review that is not theirs is not found.
type ReviewReplyUsecase struct {
	replies       domain.ReviewReplyRepository
	reviews       domain.EngagementRepository
	products      domain.ProductRepository
	users         domain.UserRepository
	notifications domain.NotificationRepository
}

func NewReviewReplyUsecase(
	replies domain.ReviewReplyRepository,
	reviews domain.EngagementRepository,
	products domain.ProductRepository,
	users domain.UserRepository,
	notifications domain.NotificationRepository,
) *ReviewReplyUsecase {
	return &ReviewReplyUsecase{
		replies: replies, reviews: reviews, products: products, users: users, notifications: notifications,
	}
}

// Inbox lists the reviews of the seller's products, newest first.
func (u *ReviewReplyUsecase) Inbox(
	ctx context.Context,
	sellerID model.ID,
	unrepliedOnly bool,
	page model.PageRequest,
) ([]model.SellerReviewView, model.PageMeta, error) {
	reviews, meta, err := u.replies.PageForSeller(ctx, sellerID, unrepliedOnly, page)
	if err != nil {
		return nil, meta, err
	}
	ids := make([]model.ID, 0, len(reviews))
	for _, review := range reviews {
		ids = append(ids, review.ProductID)
	}
	products, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return nil, meta, err
	}
	names := make(map[model.ID]string, len(products))
	for _, product := range products {
		names[product.ID] = product.Name
	}
	views := make([]model.SellerReviewView, 0, len(reviews))
	for _, review := range reviews {
		views = append(views, model.SellerReviewView{Review: review, ProductName: names[review.ProductID]})
	}
	return views, meta, nil
}

// Reply sets or replaces the reply. The customer hears of the first one only,
// not of every correction.
func (u *ReviewReplyUsecase) Reply(
	ctx context.Context,
	sellerID, reviewID model.ID,
	req model.ReviewReplyRequest,
) error {
	text := strings.TrimSpace(req.Reply)
	if !lengthWithin(text, model.ReviewReplyMinLength, model.ReviewReplyMaxLength) {
		return domain.ErrInvalidReviewReply
	}
	review, err := u.reviews.FindReview(ctx, reviewID)
	if err != nil {
		return err
	}
	if review == nil || review.SellerID != sellerID {
		return domain.ErrNotFound
	}
	saved, err := u.replies.SetReply(ctx, reviewID, sellerID, text, time.Now().UTC())
	if err != nil {
		return err
	}
	if !saved {
		return domain.ErrNotFound
	}
	if review.SellerReply == "" {
		// Best effort: the reply stays when the notification cannot be written.
		if err := u.notify(ctx, *review, text); err != nil {
			slog.WarnContext(ctx, "review reply notification failed", "review_id", reviewID.Hex(), "error", err)
		}
	}
	return nil
}

// Remove takes the seller's own reply back.
func (u *ReviewReplyUsecase) Remove(ctx context.Context, sellerID, reviewID model.ID) error {
	review, err := u.reviews.FindReview(ctx, reviewID)
	if err != nil {
		return err
	}
	if review == nil || review.SellerID != sellerID {
		return domain.ErrNotFound
	}
	removed, err := u.replies.RemoveReply(ctx, reviewID)
	if err == nil && !removed {
		return domain.ErrNotFound
	}
	return err
}

func (u *ReviewReplyUsecase) notify(ctx context.Context, review model.Review, reply string) error {
	customer, err := u.users.FindByID(ctx, review.CustomerID)
	if err != nil || customer == nil || customer.DeletedAt != nil {
		return err
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: review.CustomerID,
		Type:   model.NotificationTypeReviewReply,
		Title:  "The shop replied to your review",
		Body:   reply,
		Data:   map[string]string{"product_id": review.ProductID.Hex(), "review_id": review.ID.Hex()},
	}})
}
