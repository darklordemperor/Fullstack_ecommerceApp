package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateReviewReplies (v35) writes the product's seller on each review and
// indexes a seller's reviews, newest first. Reviews of products that are gone
// have no seller and cannot be replied to.
func migrateReviewReplies(ctx context.Context, db *mongo.Database) error {
	reviews := db.Collection("reviews")
	cursor, err := reviews.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$match", Value: bson.M{"seller_id": bson.M{"$exists": false}}}},
		{{Key: "$lookup", Value: bson.M{
			"from": "products", "localField": "product_id", "foreignField": "_id", "as": "product",
		}}},
		{{Key: "$match", Value: bson.M{"product.0": bson.M{"$exists": true}}}},
		{{Key: "$project", Value: bson.M{"seller_id": bson.M{"$first": "$product.seller_id"}}}},
		{{Key: "$merge", Value: bson.M{"into": "reviews", "whenMatched": "merge", "whenNotMatched": "discard"}}},
	})
	if err != nil {
		return fmt.Errorf("backfill review sellers: %w", err)
	}
	if err := cursor.Close(ctx); err != nil {
		return fmt.Errorf("backfill review sellers: %w", err)
	}
	_, err = reviews.Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "created_at", Value: -1}, {Key: "_id", Value: -1}},
		Options: options.Index().SetName("review_seller_created"),
	})
	if err != nil {
		return fmt.Errorf("create review seller index: %w", err)
	}
	return nil
}
