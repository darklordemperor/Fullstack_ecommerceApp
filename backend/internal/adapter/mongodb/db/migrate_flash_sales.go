package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateFlashSales indexes flash sales (per product window, per seller,
// running sales by end), the per-checkout claims and the unique
// per-customer allowance counters.
func migrateFlashSales(ctx context.Context, db *mongo.Database) error {
	steps := []struct {
		collection string
		indexes    []mongo.IndexModel
	}{
		{"flash_sales", []mongo.IndexModel{
			{
				Keys:    bson.D{{Key: "product_id", Value: 1}, {Key: "starts_at", Value: 1}, {Key: "ends_at", Value: 1}},
				Options: options.Index().SetName("flash_sale_product_window"),
			},
			{
				Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "starts_at", Value: -1}},
				Options: options.Index().SetName("flash_sale_seller_newest"),
			},
			{
				Keys:    bson.D{{Key: "ends_at", Value: 1}, {Key: "starts_at", Value: 1}},
				Options: options.Index().SetName("flash_sale_running"),
			},
		}},
		{"flash_sale_claims", []mongo.IndexModel{
			{
				Keys:    bson.D{{Key: "checkout_id", Value: 1}, {Key: "status", Value: 1}},
				Options: options.Index().SetName("flash_sale_claim_checkout"),
			},
			{
				Keys:    bson.D{{Key: "user_id", Value: 1}},
				Options: options.Index().SetName("flash_sale_claim_user"),
			},
		}},
		{"flash_sale_customers", []mongo.IndexModel{
			{
				Keys:    bson.D{{Key: "sale_id", Value: 1}, {Key: "user_id", Value: 1}},
				Options: options.Index().SetName("flash_sale_customer_allowance").SetUnique(true),
			},
			{
				Keys:    bson.D{{Key: "user_id", Value: 1}},
				Options: options.Index().SetName("flash_sale_customer_user"),
			},
		}},
	}
	for _, step := range steps {
		if _, err := db.Collection(step.collection).Indexes().CreateMany(ctx, step.indexes); err != nil {
			return fmt.Errorf("create %s indexes: %w", step.collection, err)
		}
	}
	return nil
}
