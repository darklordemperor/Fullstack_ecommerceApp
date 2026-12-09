package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migratePayouts indexes the seller ledger (one sale and one reversal per
// order; payouts carry no order and are left out of that index), the
// per-seller payout lock, payouts and payout accounts.
func migratePayouts(ctx context.Context, db *mongo.Database) error {
	steps := []struct {
		collection string
		indexes    []mongo.IndexModel
	}{
		{"seller_ledger", []mongo.IndexModel{
			{
				Keys: bson.D{{Key: "order_id", Value: 1}, {Key: "kind", Value: 1}},
				Options: options.Index().SetName("seller_ledger_order_kind").SetUnique(true).
					SetPartialFilterExpression(bson.M{"order_id": bson.M{"$exists": true}}),
			},
			{Keys: bson.D{{Key: "seller_id", Value: 1}, {Key: "available_at", Value: 1}}, Options: options.Index().SetName("seller_ledger_available")},
			{Keys: bson.D{{Key: "seller_id", Value: 1}, {Key: "created_at", Value: -1}}, Options: options.Index().SetName("seller_ledger_newest")},
		}},
		{"seller_balances", []mongo.IndexModel{
			{Keys: bson.D{{Key: "seller_id", Value: 1}}, Options: options.Index().SetName("seller_balance_seller").SetUnique(true)},
		}},
		{"seller_payouts", []mongo.IndexModel{
			{Keys: bson.D{{Key: "seller_id", Value: 1}, {Key: "created_at", Value: -1}}, Options: options.Index().SetName("seller_payout_seller")},
			{Keys: bson.D{{Key: "created_at", Value: -1}}, Options: options.Index().SetName("seller_payout_newest")},
		}},
		{"seller_payout_accounts", []mongo.IndexModel{
			{Keys: bson.D{{Key: "seller_id", Value: 1}}, Options: options.Index().SetName("seller_payout_account_seller").SetUnique(true)},
		}},
	}
	for _, step := range steps {
		if _, err := db.Collection(step.collection).Indexes().CreateMany(ctx, step.indexes); err != nil {
			return fmt.Errorf("create %s indexes: %w", step.collection, err)
		}
	}
	return nil
}
