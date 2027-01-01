package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateCartReminders indexes the carts waiting for a reminder (a partial
// index, so the others cost nothing) and turns reminders on for customers who
// saved their preferences before they existed. A cart left before this is not
// reminded about until it changes, so nobody hears of a cart from last year.
func migrateCartReminders(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("carts").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "updated_at", Value: 1}},
		Options: options.Index().SetName("cart_reminder").
			SetPartialFilterExpression(bson.M{"reminder": "waiting"}),
	}); err != nil {
		return fmt.Errorf("create cart reminder index: %w", err)
	}
	if _, err := db.Collection("notification_preferences").UpdateMany(ctx,
		bson.M{"cart_reminders": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"cart_reminders": true}},
	); err != nil {
		return fmt.Errorf("backfill cart_reminders preference: %w", err)
	}
	return nil
}
