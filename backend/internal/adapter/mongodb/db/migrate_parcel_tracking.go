package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateParcelTracking (v34) indexes shipped orders by carrier, those whose
// parcel was checked longest ago first. Other orders are not in it.
func migrateParcelTracking(ctx context.Context, db *mongo.Database) error {
	_, err := db.Collection("orders").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "tracking_carrier", Value: 1}, {Key: "parcel_checked_at", Value: 1}},
		Options: options.Index().SetName("shipped_parcels_to_check").
			SetPartialFilterExpression(bson.M{"status": "shipped"}),
	})
	if err != nil {
		return fmt.Errorf("create parcel tracking index: %w", err)
	}
	return nil
}
