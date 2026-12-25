package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateHiddenProducts indexes the products sellers hid: they are few, and
// every catalog count takes them off its total.
func migrateHiddenProducts(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("products").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "hidden", Value: 1}, {Key: "seller_id", Value: 1}},
		Options: options.Index().SetName("product_hidden").
			SetPartialFilterExpression(bson.M{"hidden": true}),
	}); err != nil {
		return fmt.Errorf("create hidden product index: %w", err)
	}
	return nil
}
