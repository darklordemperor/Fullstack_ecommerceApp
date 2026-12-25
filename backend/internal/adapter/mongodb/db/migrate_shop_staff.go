package db

import (
	"context"
	"fmt"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateShopStaff allows an address once per shop and one shop per account,
// and drops the staff log after its retention.
func migrateShopStaff(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("shop_staff").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "shop_id", Value: 1}, {Key: "email", Value: 1}},
			Options: options.Index().SetName("shop_staff_shop_email").SetUnique(true),
		},
		{
			Keys: bson.D{{Key: "user_id", Value: 1}},
			Options: options.Index().SetName("shop_staff_user").SetUnique(true).
				SetPartialFilterExpression(bson.M{"user_id": bson.M{"$exists": true}}),
		},
		{
			Keys:    bson.D{{Key: "email", Value: 1}},
			Options: options.Index().SetName("shop_staff_email"),
		},
	}); err != nil {
		return fmt.Errorf("create shop staff indexes: %w", err)
	}
	if _, err := db.Collection("shop_staff_activity").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "shop_id", Value: 1}, {Key: "_id", Value: -1}},
			Options: options.Index().SetName("shop_staff_activity_shop"),
		},
		{
			Keys:    bson.D{{Key: "user_id", Value: 1}},
			Options: options.Index().SetName("shop_staff_activity_user"),
		},
		{
			Keys: bson.D{{Key: "created_at", Value: 1}},
			Options: options.Index().SetName("shop_staff_activity_ttl").
				SetExpireAfterSeconds(int32(model.StaffActivityRetention.Seconds())),
		},
	}); err != nil {
		return fmt.Errorf("create shop staff activity indexes: %w", err)
	}
	return nil
}
