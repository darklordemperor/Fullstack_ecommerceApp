package db

import (
	"context"
	"fmt"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateShopRefunds indexes the refunds of orders cancelled by their shop
// that are not completed yet, for the worker that sends them to the provider.
func migrateShopRefunds(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("refund_requests").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "by_shop", Value: 1}, {Key: "next_reconcile_at", Value: 1}},
		Options: options.Index().SetName("refund_by_shop_waiting").SetPartialFilterExpression(bson.M{
			"by_shop": true, "status": model.RefundStatusApprovedPendingProvider,
		}),
	}); err != nil {
		return fmt.Errorf("create shop refund index: %w", err)
	}
	return nil
}
