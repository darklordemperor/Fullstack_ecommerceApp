package repository

import (
	"context"
	"errors"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

var _ domain.ProductCategoryRepository = (*ProductCategoryRepository)(nil)

// categoryListID is the only document of the collection.
const categoryListID = "catalog"

// ProductCategoryRepository keeps the whole list in one document, so its
// order and names always change together.
type ProductCategoryRepository struct {
	lists    *mongo.Collection
	products *mongo.Collection
}

func NewProductCategoryRepository(db *mongo.Database) *ProductCategoryRepository {
	return &ProductCategoryRepository{lists: db.Collection("product_categories"), products: db.Collection("products")}
}

type categoryDocument struct {
	Code   string `bson:"code"`
	NameEN string `bson:"name_en"`
	NameTH string `bson:"name_th"`
}

func (r *ProductCategoryRepository) Get(ctx context.Context) (model.ProductCategoryList, error) {
	var document struct {
		Version int64              `bson:"version"`
		Items   []categoryDocument `bson:"items"`
	}
	err := r.lists.FindOne(ctx, bson.M{"_id": categoryListID}).Decode(&document)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return model.DefaultProductCategories(), nil
	}
	if err != nil {
		return model.ProductCategoryList{}, fmt.Errorf("find product categories: %w", err)
	}
	list := model.ProductCategoryList{Version: document.Version, Items: make([]model.ProductCategory, 0, len(document.Items))}
	for _, item := range document.Items {
		list.Items = append(list.Items, model.ProductCategory(item))
	}
	return list, nil
}

func (r *ProductCategoryRepository) Save(ctx context.Context, version int64, items []model.ProductCategory) (bool, error) {
	documents := make([]categoryDocument, 0, len(items))
	for _, item := range items {
		documents = append(documents, categoryDocument(item))
	}
	changes := bson.M{"version": version + 1, "items": documents, "updated_at": time.Now().UTC()}
	if version == 0 {
		changes["_id"] = categoryListID
		_, err := r.lists.InsertOne(ctx, changes)
		if mongo.IsDuplicateKeyError(err) {
			return false, nil
		}
		return err == nil, err
	}
	result, err := r.lists.UpdateOne(ctx, bson.M{"_id": categoryListID, "version": version}, bson.M{"$set": changes})
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *ProductCategoryRepository) InUse(ctx context.Context, codes []string) (bool, error) {
	err := r.products.FindOne(ctx, bson.M{"category": bson.M{"$in": codes}}).Err()
	if errors.Is(err, mongo.ErrNoDocuments) {
		return false, nil
	}
	return err == nil, err
}
