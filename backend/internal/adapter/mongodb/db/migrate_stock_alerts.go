package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateStockAlerts allows one low-stock limit per seller and product, and
// lists a seller's limits.
func migrateStockAlerts(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("stock_alerts").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "product_id", Value: 1}},
		Options: options.Index().SetName("stock_alert_seller_product").SetUnique(true),
	}); err != nil {
		return fmt.Errorf("create stock alert index: %w", err)
	}
	return nil
}
