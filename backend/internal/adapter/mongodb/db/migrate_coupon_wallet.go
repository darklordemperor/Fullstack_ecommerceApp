package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateCouponWallet keeps a voucher once per customer, and drops the ones
// that ended a while ago (expires_at).
func migrateCouponWallet(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("coupon_wallet").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "coupon_id", Value: 1}},
			Options: options.Index().SetUnique(true).SetName("coupon_wallet_once"),
		},
		{
			Keys:    bson.D{{Key: "expires_at", Value: 1}},
			Options: options.Index().SetExpireAfterSeconds(0).SetName("coupon_wallet_expiry"),
		},
	}); err != nil {
		return fmt.Errorf("create coupon wallet indexes: %w", err)
	}
	return nil
}
