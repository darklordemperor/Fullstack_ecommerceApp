package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migratePush indexes the notifications waiting for push (a partial index,
// so delivered notifications cost nothing), device tokens (unique, by
// account) and the per-customer push preferences.
func migratePush(ctx context.Context, db *mongo.Database) error {
	steps := []struct {
		collection string
		indexes    []mongo.IndexModel
	}{
		{"notifications", []mongo.IndexModel{{
			Keys: bson.D{{Key: "push_available_at", Value: 1}, {Key: "_id", Value: 1}},
			Options: options.Index().SetName("notification_push_pending").
				SetPartialFilterExpression(bson.M{"push_state": "pending"}),
		}}},
		{"push_tokens", []mongo.IndexModel{
			{Keys: bson.D{{Key: "token", Value: 1}}, Options: options.Index().SetName("push_token_unique").SetUnique(true)},
			{Keys: bson.D{{Key: "user_id", Value: 1}, {Key: "updated_at", Value: -1}}, Options: options.Index().SetName("push_token_user")},
		}},
		{"notification_preferences", []mongo.IndexModel{
			{Keys: bson.D{{Key: "user_id", Value: 1}}, Options: options.Index().SetName("notification_preferences_user").SetUnique(true)},
		}},
	}
	for _, step := range steps {
		if _, err := db.Collection(step.collection).Indexes().CreateMany(ctx, step.indexes); err != nil {
			return fmt.Errorf("create %s indexes: %w", step.collection, err)
		}
	}
	return nil
}
