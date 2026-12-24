package usecase

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ReviewVoteUsecase counts the customers a review helped, one vote each.
type ReviewVoteUsecase struct {
	votes   domain.ReviewVoteRepository
	reviews domain.EngagementRepository
	tx      domain.TransactionManager
}

func NewReviewVoteUsecase(
	votes domain.ReviewVoteRepository,
	reviews domain.EngagementRepository,
	tx domain.TransactionManager,
) *ReviewVoteUsecase {
	return &ReviewVoteUsecase{votes: votes, reviews: reviews, tx: tx}
}

// Vote marks the review as helpful; voting twice changes nothing. Its author
// and the shop that sells the product cannot vote: both gain from the count.
func (u *ReviewVoteUsecase) Vote(ctx context.Context, userID, reviewID model.ID) error {
	review, err := u.reviews.FindReview(ctx, reviewID)
	if err != nil {
		return err
	}
	if review == nil {
		return domain.ErrNotFound
	}
	if review.CustomerID == userID || review.SellerID == userID {
		return domain.ErrOwnReviewVote
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		return u.votes.Add(txCtx, &model.ReviewVote{
			ReviewID: reviewID, ProductID: review.ProductID, UserID: userID, CreatedAt: time.Now().UTC(),
		})
	})
}

// Withdraw takes the vote back; without one it changes nothing.
func (u *ReviewVoteUsecase) Withdraw(ctx context.Context, userID, reviewID model.ID) error {
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		return u.votes.Remove(txCtx, reviewID, userID)
	})
}

// VotedIn lists the product's reviews the user marked as helpful.
func (u *ReviewVoteUsecase) VotedIn(ctx context.Context, userID, productID model.ID) ([]model.ID, error) {
	return u.votes.VotedIn(ctx, userID, productID)
}
