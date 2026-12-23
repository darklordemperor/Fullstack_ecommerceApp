package repository

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

var _ domain.ReviewReplyRepository = (*ReviewReplyRepository)(nil)

// ReviewReplyRepository keeps sellers' replies on the reviews themselves.
type ReviewReplyRepository struct{ reviews *mongo.Collection }

func NewReviewReplyRepository(db *mongo.Database) *ReviewReplyRepository {
	return &ReviewReplyRepository{reviews: db.Collection("reviews")}
}

func (r *ReviewReplyRepository) PageForSeller(
	ctx context.Context,
	sellerID model.ID,
	unrepliedOnly bool,
	page model.PageRequest,
) ([]model.Review, model.PageMeta, error) {
	filter := bson.M{"seller_id": sellerID}
	if unrepliedOnly {
		filter["seller_reply"] = bson.M{"$exists": false}
	}
	sort := bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}
	return findPage[model.Review](ctx, r.reviews, filter, sort, page)
}

func (r *ReviewReplyRepository) SetReply(
	ctx context.Context,
	reviewID, sellerID model.ID,
	reply string,
	at time.Time,
) (bool, error) {
	result, err := r.reviews.UpdateOne(ctx,
		bson.M{"_id": reviewID, "seller_id": sellerID},
		bson.M{"$set": bson.M{"seller_reply": reply, "seller_replied_at": at.UTC()}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *ReviewReplyRepository) RemoveReply(ctx context.Context, reviewID model.ID) (bool, error) {
	result, err := r.reviews.UpdateOne(ctx,
		bson.M{"_id": reviewID, "seller_reply": bson.M{"$exists": true}},
		bson.M{"$unset": bson.M{"seller_reply": "", "seller_replied_at": ""}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}
