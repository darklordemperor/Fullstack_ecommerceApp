package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateWishlistShares finds a shared wishlist by the code of its link.
func migrateWishlistShares(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("wishlist_shares").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "code", Value: 1}},
		Options: options.Index().SetName("wishlist_share_code").SetUnique(true),
	}); err != nil {
		return fmt.Errorf("create wishlist share index: %w", err)
	}
	return nil
}
