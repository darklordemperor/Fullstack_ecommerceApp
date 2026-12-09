package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateWishlistDeals indexes wishlists by product for the price-drop
// fanout and turns the new wishlist_deals push preference on for customers
// who saved their preferences before it existed (the default is on).
func migrateWishlistDeals(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("wishlists").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "product_id", Value: 1}, {Key: "user_id", Value: 1}},
		Options: options.Index().SetName("wishlist_product_user"),
	}); err != nil {
		return fmt.Errorf("create wishlist product index: %w", err)
	}
	if _, err := db.Collection("notification_preferences").UpdateMany(ctx,
		bson.M{"wishlist_deals": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"wishlist_deals": true}},
	); err != nil {
		return fmt.Errorf("backfill wishlist_deals preference: %w", err)
	}
	return nil
}
