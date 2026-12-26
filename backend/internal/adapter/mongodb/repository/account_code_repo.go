package repository

import (
	"context"
	"errors"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.AccountCodeRepository = (*AccountCodeRepository)(nil)

// AccountCodeRepository keeps one emailed code per (user_id, purpose), backed
// by the unique index and TTL cleanup created in migration v18.
type AccountCodeRepository struct {
	collection *mongo.Collection
}

func NewAccountCodeRepository(db *mongo.Database) *AccountCodeRepository {
	return &AccountCodeRepository{collection: db.Collection("account_codes")}
}

// Replace upserts on (user_id, purpose). An existing document keeps its _id
// (MongoDB forbids changing it) but gets the new hash, expiry and a zero
// attempt count; code.ID is set to the stored id.
func (r *AccountCodeRepository) Replace(ctx context.Context, code *model.AccountCode) error {
	var stored model.AccountCode
	err := r.collection.FindOneAndUpdate(
		ctx,
		bson.M{"user_id": code.UserID, "purpose": code.Purpose},
		bson.M{
			"$set": bson.M{
				"code_hash":  code.CodeHash,
				"email":      code.Email,
				"attempts":   0,
				"expires_at": code.ExpiresAt.UTC(),
				"created_at": code.CreatedAt.UTC(),
			},
			"$setOnInsert": bson.M{"_id": model.NewID()},
		},
		options.FindOneAndUpdate().SetUpsert(true).SetReturnDocument(options.After),
	).Decode(&stored)
	if err != nil {
		return err
	}
	code.ID = stored.ID
	code.Attempts = 0
	return nil
}

func (r *AccountCodeRepository) Find(
	ctx context.Context,
	userID model.ID,
	purpose string,
) (*model.AccountCode, error) {
	var code model.AccountCode
	err := r.collection.FindOne(ctx, bson.M{"user_id": userID, "purpose": purpose}).Decode(&code)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &code, nil
}

func (r *AccountCodeRepository) ClaimAttempt(
	ctx context.Context,
	id model.ID,
	maxAttempts int,
	now time.Time,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{
			"_id":        id,
			"attempts":   bson.M{"$lt": maxAttempts},
			"expires_at": bson.M{"$gt": now.UTC()},
		},
		bson.M{"$inc": bson.M{"attempts": 1}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *AccountCodeRepository) Consume(ctx context.Context, id model.ID) (bool, error) {
	result, err := r.collection.DeleteOne(ctx, bson.M{"_id": id})
	if err != nil {
		return false, err
	}
	return result.DeletedCount == 1, nil
}
