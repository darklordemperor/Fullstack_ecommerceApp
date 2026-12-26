package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateScheduledProducts indexes the few products waiting for their time.
func migrateScheduledProducts(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("products").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "publish_at", Value: 1}},
		Options: options.Index().SetName("product_publish_at").
			SetPartialFilterExpression(bson.M{"publish_at": bson.M{"$exists": true}}),
	}); err != nil {
		return fmt.Errorf("create scheduled product index: %w", err)
	}
	return nil
}
