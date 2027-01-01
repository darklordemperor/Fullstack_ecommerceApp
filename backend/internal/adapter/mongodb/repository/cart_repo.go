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

// Compile-time proof the MongoDB implementation satisfies the domain port.
var _ domain.CartRepository = (*CartRepository)(nil)

type CartRepository struct {
	collection *mongo.Collection
}

func NewCartRepository(db *mongo.Database) *CartRepository {
	return &CartRepository{collection: db.Collection("carts")}
}

// Get returns the user's cart, or an empty one that is not stored yet.
func (r *CartRepository) Get(ctx context.Context, userID model.ID) (*model.Cart, error) {
	var cart model.Cart
	err := r.collection.FindOne(ctx, bson.M{"user_id": userID}).Decode(&cart)
	if errors.Is(err, mongo.ErrNoDocuments) {
		cart = model.Cart{ID: model.NewID(), UserID: userID, Items: []model.CartItem{}, UpdatedAt: time.Now()}
		err = nil
	}
	if err != nil {
		return nil, err
	}
	if cart.SavedItems == nil {
		cart.SavedItems = []model.SavedCartItem{}
	}
	return &cart, nil
}

// Save stores a cart over the version it was read at. When the stored one
// has moved on, it answers ErrCartChanged and stores nothing.
func (r *CartRepository) Save(ctx context.Context, cart *model.Cart) error {
	next := *cart
	next.Version++
	next.UpdatedAt = time.Now()
	next.Reminder = ""
	if len(next.Items) > 0 {
		next.Reminder = model.CartReminderWaiting
	}
	filter := bson.M{"user_id": cart.UserID, "version": cart.Version}
	if cart.Version == 0 {
		// Not stored yet, or stored before carts had a version: null matches a
		// missing field. A cart stored meanwhile makes the insert a duplicate.
		filter["version"] = nil
	}
	result, err := r.collection.ReplaceOne(ctx, filter, next, options.Replace().SetUpsert(cart.Version == 0))
	if mongo.IsDuplicateKeyError(err) {
		return domain.ErrCartChanged
	}
	if err != nil {
		return err
	}
	if result.MatchedCount == 0 && result.UpsertedCount == 0 {
		return domain.ErrCartChanged
	}
	*cart = next
	return nil
}
