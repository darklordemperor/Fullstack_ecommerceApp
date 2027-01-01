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

var _ domain.ProductBundleRepository = (*BundleRepository)(nil)

// BundleRepository stores product_bundles.
type BundleRepository struct {
	bundles *mongo.Collection
}

func NewBundleRepository(db *mongo.Database) *BundleRepository {
	return &BundleRepository{bundles: db.Collection("product_bundles")}
}

type bundleDocument struct {
	ID              model.ID   `bson:"_id"`
	SellerID        model.ID   `bson:"seller_id"`
	Name            string     `bson:"name"`
	ProductIDs      []model.ID `bson:"product_ids"`
	DiscountPercent int        `bson:"discount_percent"`
	CreatedAt       time.Time  `bson:"created_at"`
}

func (r *BundleRepository) Create(ctx context.Context, bundle *model.ProductBundle) error {
	_, err := r.bundles.InsertOne(ctx, bundleDocument(*bundle))
	return err
}

func (r *BundleRepository) BySeller(ctx context.Context, sellerID model.ID) ([]model.ProductBundle, error) {
	return r.find(ctx, bson.M{"seller_id": sellerID})
}

func (r *BundleRepository) CountBySeller(ctx context.Context, sellerID model.ID) (int64, error) {
	return r.bundles.CountDocuments(ctx, bson.M{"seller_id": sellerID})
}

func (r *BundleRepository) WithProducts(ctx context.Context, productIDs []model.ID) ([]model.ProductBundle, error) {
	return r.find(ctx, bson.M{"product_ids": bson.M{"$in": productIDs}})
}

func (r *BundleRepository) Delete(ctx context.Context, id, sellerID model.ID) (bool, error) {
	result, err := r.bundles.DeleteOne(ctx, bson.M{"_id": id, "seller_id": sellerID})
	if err != nil {
		return false, err
	}
	return result.DeletedCount > 0, nil
}

func (r *BundleRepository) find(ctx context.Context, filter bson.M) ([]model.ProductBundle, error) {
	cursor, err := r.bundles.Find(ctx, filter, options.Find().SetSort(bson.D{{Key: "_id", Value: -1}}))
	if err != nil {
		return nil, err
	}
	var documents []bundleDocument
	if err := cursor.All(ctx, &documents); err != nil {
		return nil, err
	}
	bundles := make([]model.ProductBundle, len(documents))
	for i, document := range documents {
		bundles[i] = model.ProductBundle(document)
	}
	return bundles, nil
}
