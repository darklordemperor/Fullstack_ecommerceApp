package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateReturns indexes return requests: one per order, a customer's
// returns newest first, and a shop's queue by status.
func migrateReturns(ctx context.Context, db *mongo.Database) error {
	_, err := db.Collection("return_requests").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "order_id", Value: 1}},
			Options: options.Index().SetName("return_order").SetUnique(true),
		},
		{
			Keys:    bson.D{{Key: "customer_id", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("return_customer_recent"),
		},
		{
			Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "status", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("return_seller_status"),
		},
	})
	if err != nil {
		return fmt.Errorf("create return_requests indexes: %w", err)
	}
	return nil
}

// migrateReturnsAdmin indexes the admin returns list: open returns by how
// long they have waited, and every return newest first.
func migrateReturnsAdmin(ctx context.Context, db *mongo.Database) error {
	_, err := db.Collection("return_requests").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "status", Value: 1}, {Key: "updated_at", Value: 1}},
			Options: options.Index().SetName("return_status_waiting"),
		},
		{
			Keys:    bson.D{{Key: "created_at", Value: -1}},
			Options: options.Index().SetName("return_recent"),
		},
	})
	if err != nil {
		return fmt.Errorf("create return_requests admin indexes: %w", err)
	}
	return nil
}
