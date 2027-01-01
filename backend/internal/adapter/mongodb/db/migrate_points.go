package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migratePoints indexes loyalty points and the orders whose points are still
// to be worked out (sparse, so the others cost nothing). Orders delivered
// earlier earn nothing.
func migratePoints(ctx context.Context, db *mongo.Database) error {
	for collection, indexes := range map[string][]mongo.IndexModel{
		"point_lots": {
			{
				Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "expires_at", Value: 1}},
				Options: options.Index().SetName("point_lot_customer"),
			},
			{
				Keys:    bson.D{{Key: "order_id", Value: 1}, {Key: "kind", Value: 1}},
				Options: options.Index().SetName("point_lot_order").SetUnique(true),
			},
		},
		"point_spends": {{Keys: bson.D{{Key: "user_id", Value: 1}}, Options: options.Index().SetName("point_spend_customer")}},
		"point_entries": {{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("point_entry_customer"),
		}},
		// Created here because a transaction may be the first to write it.
		"point_accounts": {{Keys: bson.D{{Key: "owed", Value: 1}}, Options: options.Index().SetName("point_account_owed")}},
		"orders": {{
			Keys:    bson.D{{Key: "points_due_at", Value: 1}},
			Options: options.Index().SetName("order_points_due").SetSparse(true),
		}},
	} {
		if _, err := db.Collection(collection).Indexes().CreateMany(ctx, indexes); err != nil {
			return fmt.Errorf("create %s points indexes: %w", collection, err)
		}
	}
	return nil
}
