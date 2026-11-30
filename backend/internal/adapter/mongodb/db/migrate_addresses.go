package db

import (
	"context"
	"fmt"
	"strings"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

const addressBackfillBatchSize = 500

// migrateLegacyAddressBook (v17) converts each user's single free-text
// `address` into the first, default entry of the embedded address book. The
// text goes into line1 and the account name becomes the recipient; there is no
// phone or structured location, so clients show the entry as needing review.
// The legacy `address` field is kept as the mirror older clients read.
//
// The update filter repeats the selection, so re-running the migration or a
// concurrent address-book write never adds a second entry.
func migrateLegacyAddressBook(ctx context.Context, db *mongo.Database) error {
	users := db.Collection("users")
	pending := bson.M{
		"address": bson.M{"$type": "string", "$ne": ""},
		"$or": bson.A{
			bson.M{"addresses": bson.M{"$exists": false}},
			bson.M{"addresses": bson.M{"$size": 0}},
		},
	}
	cursor, err := users.Find(
		ctx,
		pending,
		options.Find().SetProjection(bson.M{"_id": 1, "name": 1, "lastname": 1, "address": 1}),
	)
	if err != nil {
		return fmt.Errorf("find users with legacy addresses: %w", err)
	}
	defer cursor.Close(ctx)

	now := time.Now().UTC()
	writes := make([]mongo.WriteModel, 0, addressBackfillBatchSize)
	flush := func() error {
		if len(writes) == 0 {
			return nil
		}
		if _, err := users.BulkWrite(ctx, writes, options.BulkWrite().SetOrdered(false)); err != nil {
			return fmt.Errorf("backfill address books: %w", err)
		}
		writes = writes[:0]
		return nil
	}
	for cursor.Next(ctx) {
		var legacy struct {
			ID       model.ID `bson:"_id"`
			Name     string   `bson:"name"`
			Lastname string   `bson:"lastname"`
			Address  string   `bson:"address"`
		}
		if err := cursor.Decode(&legacy); err != nil {
			return fmt.Errorf("decode legacy address: %w", err)
		}
		text := strings.TrimSpace(legacy.Address)
		if text == "" {
			continue
		}
		entry := model.Address{
			ID:            model.NewID(),
			RecipientName: strings.TrimSpace(legacy.Name + " " + legacy.Lastname),
			Line1:         text,
			IsDefault:     true,
			CreatedAt:     now,
			UpdatedAt:     now,
		}
		filter := bson.M{"_id": legacy.ID}
		for key, value := range pending {
			filter[key] = value
		}
		writes = append(writes, mongo.NewUpdateOneModel().
			SetFilter(filter).
			SetUpdate(bson.M{"$set": bson.M{"addresses": []model.Address{entry}}}))
		if len(writes) == addressBackfillBatchSize {
			if err := flush(); err != nil {
				return err
			}
		}
	}
	if err := cursor.Err(); err != nil {
		return fmt.Errorf("iterate legacy addresses: %w", err)
	}
	return flush()
}
