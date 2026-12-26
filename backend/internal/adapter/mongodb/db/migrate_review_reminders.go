package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateReviewReminders indexes the delivered orders waiting for a review
// reminder (a partial index, so the others cost nothing) and turns reminders
// on for customers who saved their preferences before they existed. Orders
// delivered earlier are never reminded about.
func migrateReviewReminders(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("orders").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "delivered_at", Value: 1}},
		Options: options.Index().SetName("order_review_reminder").
			SetPartialFilterExpression(bson.M{"review_reminder": "waiting"}),
	}); err != nil {
		return fmt.Errorf("create review reminder index: %w", err)
	}
	if _, err := db.Collection("notification_preferences").UpdateMany(ctx,
		bson.M{"review_reminders": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"review_reminders": true}},
	); err != nil {
		return fmt.Errorf("backfill review_reminders preference: %w", err)
	}
	return nil
}
