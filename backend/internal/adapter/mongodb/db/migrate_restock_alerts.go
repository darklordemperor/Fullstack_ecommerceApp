package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateRestockAlerts indexes back-in-stock subscriptions: one per customer
// and product, the sweep over waiting alerts, and each seller's demand.
func migrateRestockAlerts(ctx context.Context, db *mongo.Database) error {
	alerts := db.Collection("restock_alerts")
	indexes := []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "product_id", Value: 1}},
			Options: options.Index().SetName("restock_alert_subscriber").SetUnique(true),
		},
		{
			Keys:    bson.D{{Key: "status", Value: 1}, {Key: "product_id", Value: 1}},
			Options: options.Index().SetName("restock_alert_status_product"),
		},
		{
			Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "status", Value: 1}},
			Options: options.Index().SetName("restock_alert_seller_demand"),
		},
	}
	if _, err := alerts.Indexes().CreateMany(ctx, indexes); err != nil {
		return fmt.Errorf("create restock alert indexes: %w", err)
	}
	return nil
}
