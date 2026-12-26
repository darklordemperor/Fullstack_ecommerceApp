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

var _ domain.ShopNewsRepository = (*ShopNewsRepository)(nil)

// ShopNewsRepository keeps shop news in shop_news and one counter per shop in
// shop_news_locks.
type ShopNewsRepository struct {
	news, locks, notifications *mongo.Collection
}

func NewShopNewsRepository(db *mongo.Database) *ShopNewsRepository {
	return &ShopNewsRepository{
		news: db.Collection("shop_news"), locks: db.Collection("shop_news_locks"),
		notifications: db.Collection("notifications"),
	}
}

type shopNewsDocument struct {
	ID         model.ID   `bson:"_id"`
	SellerID   model.ID   `bson:"seller_id"`
	SellerName string     `bson:"seller_name"`
	Text       string     `bson:"text"`
	ProductID  *model.ID  `bson:"product_id,omitempty"`
	CreatedAt  time.Time  `bson:"created_at"`
	RemovedAt  *time.Time `bson:"removed_at,omitempty"`
}

func (r *ShopNewsRepository) Lock(ctx context.Context, sellerID model.ID) error {
	_, err := r.locks.UpdateOne(ctx, bson.M{"_id": sellerID},
		bson.M{"$inc": bson.M{"news": 1}}, options.UpdateOne().SetUpsert(true))
	return err
}

func (r *ShopNewsRepository) CountSince(ctx context.Context, sellerID model.ID, since time.Time) (int, error) {
	count, err := r.news.CountDocuments(ctx, bson.M{"seller_id": sellerID, "created_at": bson.M{"$gt": since}})
	return int(count), err
}

func (r *ShopNewsRepository) Create(ctx context.Context, news *model.ShopNews) error {
	_, err := r.news.InsertOne(ctx, shopNewsDocument(*news))
	return err
}

func (r *ShopNewsRepository) FindByID(ctx context.Context, id model.ID) (*model.ShopNews, error) {
	var stored shopNewsDocument
	err := r.news.FindOne(ctx, bson.M{"_id": id}).Decode(&stored)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	news := model.ShopNews(stored)
	return &news, nil
}

func (r *ShopNewsRepository) Latest(ctx context.Context, sellerID model.ID, limit int) ([]model.ShopNews, error) {
	return r.list(ctx, bson.M{"seller_id": sellerID, "removed_at": bson.M{"$exists": false}}, limit)
}

// All is every message of the shop, removed ones included, for its export.
func (r *ShopNewsRepository) All(ctx context.Context, sellerID model.ID) ([]model.ShopNews, error) {
	return r.list(ctx, bson.M{"seller_id": sellerID}, 0)
}

// list reads newest first; limit 0 is all of them.
func (r *ShopNewsRepository) list(ctx context.Context, filter bson.M, limit int) ([]model.ShopNews, error) {
	cursor, err := r.news.Find(ctx, filter,
		options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}}).SetLimit(int64(limit)))
	if err != nil {
		return nil, err
	}
	var stored []shopNewsDocument
	if err := cursor.All(ctx, &stored); err != nil {
		return nil, err
	}
	news := make([]model.ShopNews, len(stored))
	for i := range stored {
		news[i] = model.ShopNews(stored[i])
	}
	return news, nil
}

func (r *ShopNewsRepository) Remove(ctx context.Context, id model.ID, at time.Time) (bool, error) {
	result, err := r.news.UpdateOne(ctx,
		bson.M{"_id": id, "removed_at": bson.M{"$exists": false}}, bson.M{"$set": bson.M{"removed_at": at}})
	if err != nil {
		return false, err
	}
	return result.ModifiedCount > 0, nil
}

func (r *ShopNewsRepository) DeleteNotifications(ctx context.Context, id model.ID) error {
	_, err := r.notifications.DeleteMany(ctx, bson.M{"data.news_id": id.Hex(), "type": model.NotificationTypeShopNews})
	return err
}
