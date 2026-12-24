package repository

import (
	"context"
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

func (r *CartRepository) Get(ctx context.Context, userID model.ID) (*model.Cart, error) {
	var cart model.Cart
	err := r.collection.FindOne(ctx, bson.M{"user_id": userID}).Decode(&cart)
	if err == mongo.ErrNoDocuments {
		cart = model.Cart{ID: model.NewID(), UserID: userID, Items: []model.CartItem{}, UpdatedAt: time.Now()}
		_, err = r.collection.InsertOne(ctx, cart)
	}
	if cart.SavedItems == nil {
		cart.SavedItems = []model.SavedCartItem{}
	}
	return &cart, err
}

func (r *CartRepository) Save(ctx context.Context, cart *model.Cart) error {
	cart.UpdatedAt = time.Now()
	_, err := r.collection.ReplaceOne(ctx, bson.M{"user_id": cart.UserID}, cart, options.Replace().SetUpsert(true))
	return err
}
