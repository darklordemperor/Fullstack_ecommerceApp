package repository

import (
	"context"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.ProductImportRepository = (*ProductImportRepository)(nil)

// ProductImportRepository keeps one counter per shop in product_imports.
type ProductImportRepository struct {
	products *mongo.Collection
	imports  *mongo.Collection
}

func NewProductImportRepository(db *mongo.Database) *ProductImportRepository {
	return &ProductImportRepository{products: db.Collection("products"), imports: db.Collection("product_imports")}
}

func (r *ProductImportRepository) LockImports(ctx context.Context, sellerID model.ID) error {
	_, err := r.imports.UpdateOne(ctx, bson.M{"_id": sellerID},
		bson.M{"$inc": bson.M{"files": 1}}, options.UpdateOne().SetUpsert(true))
	return err
}

func (r *ProductImportRepository) NamesInShop(
	ctx context.Context,
	sellerID model.ID,
	names []string,
) ([]string, error) {
	if len(names) == 0 {
		return []string{}, nil
	}
	found := []string{}
	err := r.products.Distinct(ctx, "name", bson.M{
		"seller_id": sellerID, "name": bson.M{"$in": names},
	}).Decode(&found)
	return found, err
}
