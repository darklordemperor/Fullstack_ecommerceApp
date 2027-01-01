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

var _ domain.WishlistShareRepository = (*WishlistShareRepository)(nil)

// WishlistShareRepository keeps one document per customer who shares a
// wishlist, under the customer's id.
type WishlistShareRepository struct {
	shares *mongo.Collection
}

func NewWishlistShareRepository(db *mongo.Database) *WishlistShareRepository {
	return &WishlistShareRepository{shares: db.Collection("wishlist_shares")}
}

type wishlistShareDocument struct {
	Owner     model.ID  `bson:"_id"`
	Code      string    `bson:"code"`
	CreatedAt time.Time `bson:"created_at"`
}

func (r *WishlistShareRepository) find(ctx context.Context, filter bson.M) (*wishlistShareDocument, error) {
	var document wishlistShareDocument
	err := r.shares.FindOne(ctx, filter).Decode(&document)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &document, nil
}

func (r *WishlistShareRepository) Get(ctx context.Context, owner model.ID) (*model.WishlistShare, error) {
	document, err := r.find(ctx, bson.M{"_id": owner})
	if document == nil || err != nil {
		return nil, err
	}
	return &model.WishlistShare{Code: document.Code, CreatedAt: document.CreatedAt}, nil
}

func (r *WishlistShareRepository) Owner(ctx context.Context, code string) (model.ID, error) {
	document, err := r.find(ctx, bson.M{"code": code})
	if document == nil || err != nil {
		return "", err
	}
	return document.Owner, nil
}

func (r *WishlistShareRepository) Start(ctx context.Context, owner model.ID, share model.WishlistShare) error {
	_, err := r.shares.UpdateOne(ctx, bson.M{"_id": owner},
		bson.M{"$setOnInsert": bson.M{"code": share.Code, "created_at": share.CreatedAt}},
		options.UpdateOne().SetUpsert(true))
	return err
}

func (r *WishlistShareRepository) Stop(ctx context.Context, owner model.ID) error {
	_, err := r.shares.DeleteOne(ctx, bson.M{"_id": owner})
	return err
}
