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

var _ domain.TwoFactorRepository = (*TwoFactorRepository)(nil)

// TwoFactorRepository keeps one document per administrator; its _id is the
// user's, so it needs no further index.
type TwoFactorRepository struct {
	collection *mongo.Collection
}

func NewTwoFactorRepository(db *mongo.Database) *TwoFactorRepository {
	return &TwoFactorRepository{collection: db.Collection("two_factor")}
}

type twoFactorDocument struct {
	UserID         model.ID   `bson:"_id"`
	Secret         string     `bson:"secret,omitempty"`
	Pending        string     `bson:"pending,omitempty"`
	LastStep       int64      `bson:"last_step"`
	RecoveryHashes []string   `bson:"recovery_hashes,omitempty"`
	EnabledAt      *time.Time `bson:"enabled_at,omitempty"`
}

func (r *TwoFactorRepository) Find(ctx context.Context, userID model.ID) (*model.TwoFactor, error) {
	var stored twoFactorDocument
	err := r.collection.FindOne(ctx, bson.M{"_id": userID}).Decode(&stored)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	factor := model.TwoFactor(stored)
	return &factor, nil
}

func (r *TwoFactorRepository) SavePending(ctx context.Context, userID model.ID, secret string) error {
	_, err := r.collection.UpdateOne(ctx, bson.M{"_id": userID},
		bson.M{"$set": bson.M{"pending": secret}}, options.UpdateOne().SetUpsert(true))
	return err
}

func (r *TwoFactorRepository) Enable(
	ctx context.Context, userID model.ID, pending string, step int64, recoveryHashes []string, now time.Time,
) (bool, error) {
	return r.changed(ctx,
		bson.M{"_id": userID, "pending": pending, "secret": bson.M{"$exists": false}},
		bson.M{
			"$set": bson.M{
				"secret": pending, "last_step": step, "recovery_hashes": recoveryHashes,
				"enabled_at": now, "attempts": 0,
			},
			"$unset": bson.M{"pending": ""},
		})
}

func (r *TwoFactorRepository) ClaimAttempt(
	ctx context.Context, userID model.ID, maxAttempts int, window time.Duration, now time.Time,
) (bool, error) {
	if _, err := r.changed(ctx,
		bson.M{"_id": userID, "$or": bson.A{
			bson.M{"attempts_since": bson.M{"$exists": false}},
			bson.M{"attempts_since": bson.M{"$lt": now.Add(-window)}},
		}},
		bson.M{"$set": bson.M{"attempts": 0, "attempts_since": now}},
	); err != nil {
		return false, err
	}
	return r.changed(ctx,
		bson.M{"_id": userID, "attempts": bson.M{"$lt": maxAttempts}},
		bson.M{"$inc": bson.M{"attempts": 1}})
}

func (r *TwoFactorRepository) AcceptStep(ctx context.Context, userID model.ID, step int64) (bool, error) {
	return r.changed(ctx,
		bson.M{"_id": userID, "last_step": bson.M{"$lt": step}},
		bson.M{"$set": bson.M{"last_step": step, "attempts": 0}})
}

func (r *TwoFactorRepository) UseRecoveryCode(ctx context.Context, userID model.ID, hash string) (bool, error) {
	return r.changed(ctx,
		bson.M{"_id": userID, "recovery_hashes": hash},
		bson.M{"$pull": bson.M{"recovery_hashes": hash}, "$set": bson.M{"attempts": 0}})
}

func (r *TwoFactorRepository) Delete(ctx context.Context, userID model.ID) error {
	_, err := r.collection.DeleteOne(ctx, bson.M{"_id": userID})
	return err
}

func (r *TwoFactorRepository) changed(ctx context.Context, filter, update bson.M) (bool, error) {
	result, err := r.collection.UpdateOne(ctx, filter, update)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}
