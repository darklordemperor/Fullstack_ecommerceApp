package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateBundles indexes bundles by product, which every checkout of several
// products reads, and by shop.
func migrateBundles(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("product_bundles").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{Keys: bson.D{{Key: "product_ids", Value: 1}}, Options: options.Index().SetName("bundle_products")},
		{
			Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "_id", Value: -1}},
			Options: options.Index().SetName("bundle_seller"),
		},
	}); err != nil {
		return fmt.Errorf("create bundle indexes: %w", err)
	}
	return nil
}
