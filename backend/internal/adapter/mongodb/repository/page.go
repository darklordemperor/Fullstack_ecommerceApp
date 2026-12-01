package repository

import (
	"context"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// findPage counts the records matching filter and reads one page of them in
// sort order. It always returns a non-nil slice so responses encode [].
func findPage[T any](
	ctx context.Context,
	collection *mongo.Collection,
	filter any,
	sort bson.D,
	page model.PageRequest,
) ([]T, model.PageMeta, error) {
	total, err := collection.CountDocuments(ctx, filter)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	cursor, err := collection.Find(ctx, filter, options.Find().
		SetSort(sort).
		SetSkip(page.Skip()).
		SetLimit(int64(page.Limit)))
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	defer cursor.Close(ctx)
	items := []T{}
	if err := cursor.All(ctx, &items); err != nil {
		return nil, model.PageMeta{}, err
	}
	return items, model.NewPageMeta(page, total), nil
}
