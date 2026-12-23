package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateSearchSuggestions (v36) indexes product names, so completing a
// search reads the names from the index and only the matching products.
// Shop names have an index already (seller_profiles_status_name).
func migrateSearchSuggestions(ctx context.Context, db *mongo.Database) error {
	_, err := db.Collection("products").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "name", Value: 1}}, Options: options.Index().SetName("product_name"),
	})
	if err != nil {
		return fmt.Errorf("create product name index: %w", err)
	}
	return nil
}
