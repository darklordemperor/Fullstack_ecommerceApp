package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateSalesReport indexes what the admin sales report reads by time:
// orders by payment and paid day and cancellations by day, ledger
// commissions by kind and booking day, and completed refunds by day.
func migrateSalesReport(ctx context.Context, db *mongo.Database) error {
	steps := []struct {
		collection string
		indexes    []mongo.IndexModel
	}{
		{"orders", []mongo.IndexModel{
			{Keys: bson.D{{Key: "payment_status", Value: 1}, {Key: "paid_at", Value: 1}}, Options: options.Index().SetName("sales_orders_paid_at")},
			{Keys: bson.D{{Key: "status", Value: 1}, {Key: "cancelled_at", Value: 1}}, Options: options.Index().SetName("sales_orders_cancelled_at")},
		}},
		{"seller_ledger", []mongo.IndexModel{
			{Keys: bson.D{{Key: "kind", Value: 1}, {Key: "created_at", Value: 1}}, Options: options.Index().SetName("seller_ledger_kind_created")},
		}},
		{"refund_requests", []mongo.IndexModel{
			{Keys: bson.D{{Key: "status", Value: 1}, {Key: "completed_at", Value: 1}}, Options: options.Index().SetName("refund_status_completed")},
		}},
	}
	for _, step := range steps {
		if _, err := db.Collection(step.collection).Indexes().CreateMany(ctx, step.indexes); err != nil {
			return fmt.Errorf("create %s indexes: %w", step.collection, err)
		}
	}
	return nil
}
