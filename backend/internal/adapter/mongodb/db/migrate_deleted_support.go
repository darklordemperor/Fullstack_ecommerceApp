package db

import (
	"context"
	"fmt"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

// migrateDeletedAccountSupport removes the support requests of accounts that
// were deleted before deleting an account took them along. Support photos came
// with that change, so these requests have no files to delete.
func migrateDeletedAccountSupport(ctx context.Context, db *mongo.Database) error {
	tickets := db.Collection("support_tickets")
	cursor, err := tickets.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$group", Value: bson.M{"_id": "$customer_id"}}},
		{{Key: "$lookup", Value: bson.M{
			"from": "users", "localField": "_id", "foreignField": "_id", "as": "account",
			"pipeline": bson.A{
				bson.M{"$match": bson.M{"deleted_at": bson.M{"$exists": true}}},
				bson.M{"$project": bson.M{"_id": 1}},
			},
		}}},
		{{Key: "$match", Value: bson.M{"account.0": bson.M{"$exists": true}}}},
		{{Key: "$project", Value: bson.M{"_id": 1}}},
	})
	if err != nil {
		return fmt.Errorf("find support tickets of deleted accounts: %w", err)
	}
	var customers []struct {
		ID model.ID `bson:"_id"`
	}
	if err := cursor.All(ctx, &customers); err != nil {
		return fmt.Errorf("read support tickets of deleted accounts: %w", err)
	}
	// One account at a time keeps each write small; a repeat finds the rest.
	for _, customer := range customers {
		if _, err := tickets.DeleteMany(ctx, bson.M{"customer_id": customer.ID}); err != nil {
			return fmt.Errorf("delete support tickets of a deleted account: %w", err)
		}
	}
	return nil
}
