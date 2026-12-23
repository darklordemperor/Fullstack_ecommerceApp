package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateRecommendations (v33) indexes the paid orders of a product, newest
// first ("bought together"), and a category by price ("similar products").
func migrateRecommendations(ctx context.Context, db *mongo.Database) error {
	for collection, index := range map[string]mongo.IndexModel{
		"orders": {
			Keys: bson.D{
				{Key: "items.product_id", Value: 1}, {Key: "payment_status", Value: 1}, {Key: "paid_at", Value: -1},
			},
			Options: options.Index().SetName("product_paid_orders"),
		},
		"products": {
			Keys:    bson.D{{Key: "category", Value: 1}, {Key: "price_satang", Value: 1}},
			Options: options.Index().SetName("product_category_price"),
		},
	} {
		if _, err := db.Collection(collection).Indexes().CreateOne(ctx, index); err != nil {
			return fmt.Errorf("create %s recommendation index: %w", collection, err)
		}
	}
	return nil
}
