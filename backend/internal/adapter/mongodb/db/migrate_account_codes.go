package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateAccountCodes (v18) prepares emailed one-time codes: one code per
// (user_id, purpose), and TTL cleanup once a code expires. TTL deletion is
// housekeeping only; the use case also rejects expired codes itself, because
// the TTL monitor runs about once a minute.
func migrateAccountCodes(ctx context.Context, db *mongo.Database) error {
	codes := db.Collection("account_codes")
	indexes := []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "purpose", Value: 1}},
			Options: options.Index().SetName("account_code_owner").SetUnique(true),
		},
		{
			Keys:    bson.D{{Key: "expires_at", Value: 1}},
			Options: options.Index().SetName("account_code_expiry").SetExpireAfterSeconds(0),
		},
	}
	if _, err := codes.Indexes().CreateMany(ctx, indexes); err != nil {
		return fmt.Errorf("create account code indexes: %w", err)
	}
	return nil
}
