package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateReviewVotes allows one "helpful" vote per customer and review, finds
// a customer's votes on a product, and orders reviews by their votes.
func migrateReviewVotes(ctx context.Context, db *mongo.Database) error {
	reviews := db.Collection("reviews")
	if _, err := reviews.UpdateMany(ctx,
		bson.M{"helpful_count": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"helpful_count": int64(0)}},
	); err != nil {
		return fmt.Errorf("backfill helpful counts: %w", err)
	}
	if _, err := reviews.Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{
			{Key: "product_id", Value: 1}, {Key: "helpful_count", Value: -1},
			{Key: "created_at", Value: -1}, {Key: "_id", Value: -1},
		},
		Options: options.Index().SetName("review_product_helpful"),
	}); err != nil {
		return fmt.Errorf("create helpful review index: %w", err)
	}
	if _, err := db.Collection("review_votes").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "review_id", Value: 1}, {Key: "user_id", Value: 1}},
			Options: options.Index().SetName("review_vote_once").SetUnique(true),
		},
		{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "product_id", Value: 1}},
			Options: options.Index().SetName("review_vote_user_product"),
		},
	}); err != nil {
		return fmt.Errorf("create review vote indexes: %w", err)
	}
	return nil
}
