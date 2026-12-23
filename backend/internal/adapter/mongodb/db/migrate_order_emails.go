package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateOrderEmails indexes the notifications waiting to be mailed (a partial
// index, so the others cost nothing) and turns order emails on for customers
// who saved their preferences before they existed (the default is on).
// Notifications stored earlier have no email state and are never mailed.
func migrateOrderEmails(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("notifications").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys: bson.D{{Key: "email_available_at", Value: 1}, {Key: "_id", Value: 1}},
		Options: options.Index().SetName("notification_email_pending").
			SetPartialFilterExpression(bson.M{"email_state": "pending"}),
	}); err != nil {
		return fmt.Errorf("create order email index: %w", err)
	}
	if _, err := db.Collection("notification_preferences").UpdateMany(ctx,
		bson.M{"order_emails": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"order_emails": true}},
	); err != nil {
		return fmt.Errorf("backfill order_emails preference: %w", err)
	}
	return nil
}
