package repository

import (
	"context"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"

	"ecommerce/backend/internal/domain/model"
)

// CartReminderRepository reads the carts waiting for a reminder.
type CartReminderRepository struct {
	carts *mongo.Collection
}

func NewCartReminderRepository(db *mongo.Database) *CartReminderRepository {
	return &CartReminderRepository{carts: db.Collection("carts")}
}

func (r *CartReminderRepository) Due(ctx context.Context, leftBefore time.Time, limit int) ([]model.Cart, error) {
	cursor, err := r.carts.Find(ctx,
		bson.M{"reminder": model.CartReminderWaiting, "updated_at": bson.M{"$lte": leftBefore}},
		options.Find().SetSort(bson.D{{Key: "updated_at", Value: 1}}).SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	var carts []model.Cart
	return carts, cursor.All(ctx, &carts)
}

// MarkDecided leaves a cart that was changed since it was read waiting, and
// does not count as a change itself.
func (r *CartReminderRepository) MarkDecided(ctx context.Context, cart *model.Cart) error {
	_, err := r.carts.UpdateOne(ctx,
		bson.M{"_id": cart.ID, "version": cart.Version},
		bson.M{"$unset": bson.M{"reminder": ""}},
	)
	return err
}
