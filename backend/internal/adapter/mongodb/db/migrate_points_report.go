package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migratePointsReport covers the sum of points movements by time in the admin
// sales report. Points that are left have an index by expiry already.
func migratePointsReport(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("point_entries").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{
			{Key: "created_at", Value: 1}, {Key: "kind", Value: 1}, {Key: "points", Value: 1},
		},
		Options: options.Index().SetName("point_entry_report"),
	}); err != nil {
		return fmt.Errorf("create points report index: %w", err)
	}
	return nil
}
