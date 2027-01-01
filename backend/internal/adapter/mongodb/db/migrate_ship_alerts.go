package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateShipAlerts indexes the orders whose shop or customer may still be
// told that they are not shipped (a partial index, so the others cost
// nothing). Orders placed earlier have no such day and nobody is told.
func migrateShipAlerts(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("orders").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "ship_alert", Value: 1}, {Key: "ship_by", Value: 1}},
		Options: options.Index().SetName("order_ship_alert").
			SetPartialFilterExpression(bson.M{"ship_alert": bson.M{"$exists": true}}),
	}); err != nil {
		return fmt.Errorf("create ship alert index: %w", err)
	}
	return nil
}
