package repository

import (
	"context"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.ReviewVoteRepository = (*ReviewVoteRepository)(nil)

// ReviewVoteRepository keeps the votes and the count on each review together;
// call its writes inside a transaction.
type ReviewVoteRepository struct{ votes, reviews *mongo.Collection }

func NewReviewVoteRepository(db *mongo.Database) *ReviewVoteRepository {
	return &ReviewVoteRepository{votes: db.Collection("review_votes"), reviews: db.Collection("reviews")}
}

func (r *ReviewVoteRepository) Add(ctx context.Context, vote *model.ReviewVote) error {
	// An upsert, not an insert: a duplicate key would abort the transaction.
	result, err := r.votes.UpdateOne(ctx,
		bson.M{"review_id": vote.ReviewID, "user_id": vote.UserID},
		bson.M{"$setOnInsert": bson.M{
			"_id": model.NewID(), "product_id": vote.ProductID, "created_at": vote.CreatedAt,
		}},
		options.UpdateOne().SetUpsert(true),
	)
	if err != nil || result.UpsertedCount == 0 {
		return err
	}
	counted, err := r.count(ctx, vote.ReviewID, 1)
	if err == nil && !counted {
		// Removed since it was read: leave no vote behind.
		return domain.ErrNotFound
	}
	return err
}

func (r *ReviewVoteRepository) Remove(ctx context.Context, reviewID, userID model.ID) error {
	result, err := r.votes.DeleteOne(ctx, bson.M{"review_id": reviewID, "user_id": userID})
	if err != nil || result.DeletedCount == 0 {
		return err
	}
	_, err = r.count(ctx, reviewID, -1)
	return err
}

func (r *ReviewVoteRepository) count(ctx context.Context, reviewID model.ID, delta int64) (bool, error) {
	result, err := r.reviews.UpdateOne(ctx, bson.M{"_id": reviewID}, bson.M{"$inc": bson.M{"helpful_count": delta}})
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *ReviewVoteRepository) VotedIn(ctx context.Context, userID, productID model.ID) ([]model.ID, error) {
	ids := []model.ID{}
	err := r.votes.Distinct(ctx, "review_id", bson.M{"user_id": userID, "product_id": productID}).Decode(&ids)
	return ids, err
}
