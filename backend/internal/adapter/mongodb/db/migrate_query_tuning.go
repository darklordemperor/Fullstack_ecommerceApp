package db

import (
	"context"
	"errors"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// queryTuningIndexes are the indexes migration v31 adds after explain() on
// the load-test volume (50,000 products, 200,000 orders) showed:
//   - the storefront's newest-first sort (created_at, then _id as the
//     tiebreak) could not use {created_at: -1}, so every catalog page and the
//     admin product list sorted the whole collection in memory (COLLSCAN);
//   - the same for a category page ({category, created_at} lacks _id);
//   - the sales report's "paid in the window, or created in it before paid_at
//     existed" match walked all 200,000 orders through the payment/created
//     index (774 ms); with paid_at and created_at in one index both $or
//     branches are bounded (36 ms). Likewise for cancellations, whose legacy
//     branch falls back to updated_at.
func queryTuningIndexes() []struct {
	collection string
	model      mongo.IndexModel
} {
	return []struct {
		collection string
		model      mongo.IndexModel
	}{
		{"products", mongo.IndexModel{
			Keys:    bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}},
			Options: options.Index().SetName("product_catalog_newest"),
		}},
		{"products", mongo.IndexModel{
			Keys:    bson.D{{Key: "category", Value: 1}, {Key: "created_at", Value: -1}, {Key: "_id", Value: -1}},
			Options: options.Index().SetName("product_catalog_category"),
		}},
		{"orders", mongo.IndexModel{
			Keys:    bson.D{{Key: "payment_status", Value: 1}, {Key: "paid_at", Value: 1}, {Key: "created_at", Value: 1}},
			Options: options.Index().SetName("sales_orders_paid_created"),
		}},
		{"orders", mongo.IndexModel{
			Keys:    bson.D{{Key: "status", Value: 1}, {Key: "cancelled_at", Value: 1}, {Key: "updated_at", Value: 1}},
			Options: options.Index().SetName("sales_orders_cancelled_updated"),
		}},
	}
}

// supersededByQueryTuning are the indexes that are now prefixes of a
// queryTuningIndexes entry: every query they served is served by the longer
// index, and dropping them saves the write cost of maintaining both.
var supersededByQueryTuning = []struct{ collection, name string }{
	{"products", "created_at_-1"},
	{"products", "category_1_created_at_-1"},
	{"orders", "sales_orders_paid_at"},
	{"orders", "sales_orders_cancelled_at"},
}

// migrateQueryTuning (v31) creates queryTuningIndexes, then drops the
// indexes they supersede. Re-running it is harmless.
func migrateQueryTuning(ctx context.Context, db *mongo.Database) error {
	for _, spec := range queryTuningIndexes() {
		if _, err := db.Collection(spec.collection).Indexes().CreateOne(ctx, spec.model); err != nil {
			return fmt.Errorf("create %s index: %w", spec.collection, err)
		}
	}
	for _, old := range supersededByQueryTuning {
		if err := db.Collection(old.collection).Indexes().DropOne(ctx, old.name); err != nil && !indexMissing(err) {
			return fmt.Errorf("drop %s index %s: %w", old.collection, old.name, err)
		}
	}
	return nil
}

// indexMissing reports whether a drop failed only because the index (or the
// whole collection) does not exist.
func indexMissing(err error) bool {
	var commandErr mongo.CommandError
	if errors.As(err, &commandErr) {
		// 27 IndexNotFound, 26 NamespaceNotFound.
		return commandErr.Code == 27 || commandErr.Code == 26
	}
	return false
}
