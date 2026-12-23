package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateSalesProjection (v32) indexes the paid checkouts still waiting to be
// added to sold_count. Checkouts from before it have no "pending" field:
// their sales were counted when they were paid.
func migrateSalesProjection(ctx context.Context, db *mongo.Database) error {
	_, err := db.Collection("product_sales_projection_events").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "created_at", Value: 1}},
		Options: options.Index().SetName("sales_projection_pending").
			SetPartialFilterExpression(bson.M{"pending": true}),
	})
	if err != nil {
		return fmt.Errorf("create sales projection index: %w", err)
	}
	return nil
}
