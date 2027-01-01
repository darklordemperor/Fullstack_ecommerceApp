package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateExpiryReminders indexes the points that are left by when they expire
// (saved vouchers have such an index already) and turns the reminders on for
// customers who saved their preferences before they existed.
func migrateExpiryReminders(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("point_lots").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "expires_at", Value: 1}},
		Options: options.Index().SetName("point_lot_expiry").
			SetPartialFilterExpression(bson.M{"left": bson.M{"$gt": 0}}),
	}); err != nil {
		return fmt.Errorf("create points expiry index: %w", err)
	}
	if _, err := db.Collection("notification_preferences").UpdateMany(ctx,
		bson.M{"expiry_reminders": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"expiry_reminders": true}},
	); err != nil {
		return fmt.Errorf("backfill expiry_reminders preference: %w", err)
	}
	return nil
}
