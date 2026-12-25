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

const (
	// togetherDays and togetherOrders bound how far back and how many paid
	// orders "bought together" looks at.
	togetherDays   = 365
	togetherOrders = 1000
	// togetherCustomers keeps one person's basket private: a product is
	// suggested only when at least this many customers bought it as well.
	togetherCustomers = 2
)

var _ domain.RecommendationRepository = (*RecommendationRepository)(nil)

// RecommendationRepository finds products worth suggesting.
type RecommendationRepository struct {
	products *mongo.Collection
	orders   *mongo.Collection
}

func NewRecommendationRepository(db *mongo.Database) *RecommendationRepository {
	return &RecommendationRepository{products: db.Collection("products"), orders: db.Collection("orders")}
}

func (r *RecommendationRepository) BoughtTogether(
	ctx context.Context,
	productIDs []model.ID,
	limit int,
) ([]model.ID, error) {
	// A checkout makes one order per shop; they share its payment reference.
	cursor, err := r.orders.Find(ctx, bson.M{
		"items.product_id": bson.M{"$in": productIDs},
		"payment_status":   model.PaymentStatusPaid,
		"paid_at":          bson.M{"$gte": time.Now().AddDate(0, 0, -togetherDays)},
	}, options.Find().
		SetProjection(bson.M{"payment_reference": 1}).
		SetSort(bson.D{{Key: "paid_at", Value: -1}}).
		SetLimit(togetherOrders))
	if err != nil {
		return nil, err
	}
	var orders []struct {
		Reference string `bson:"payment_reference"`
	}
	if err := cursor.All(ctx, &orders); err != nil {
		return nil, err
	}
	references := make([]string, 0, len(orders))
	for _, order := range orders {
		if order.Reference != "" {
			references = append(references, order.Reference)
		}
	}
	if len(references) == 0 {
		return []model.ID{}, nil
	}
	rows, err := aggregateAll[struct {
		ProductID model.ID `bson:"_id"`
	}](ctx, r.orders, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{
			// The index holds only references that are text.
			"payment_reference": bson.M{"$in": references, "$type": "string"},
			"payment_status":    model.PaymentStatusPaid,
		}}},
		bson.D{{Key: "$project", Value: bson.M{"customer_id": 1, "items.product_id": 1}}},
		bson.D{{Key: "$unwind", Value: "$items"}},
		bson.D{{Key: "$match", Value: bson.M{"items.product_id": bson.M{"$nin": productIDs}}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id": bson.M{"product": "$items.product_id", "customer": "$customer_id"},
		}}},
		bson.D{{Key: "$group", Value: bson.M{"_id": "$_id.product", "customers": bson.M{"$sum": 1}}}},
		bson.D{{Key: "$match", Value: bson.M{"customers": bson.M{"$gte": togetherCustomers}}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "customers", Value: -1}, {Key: "_id", Value: 1}}}},
		bson.D{{Key: "$limit", Value: limit}},
	})
	if err != nil {
		return nil, err
	}
	ids := make([]model.ID, len(rows))
	for i, row := range rows {
		ids[i] = row.ProductID
	}
	return ids, nil
}

func (r *RecommendationRepository) InCategory(ctx context.Context, picks model.CategoryPicks) ([]model.ID, error) {
	filter := bson.M{"category": picks.Category, "stock": bson.M{"$gt": 0}, "hidden": notHidden}
	if picks.MaxSatang > 0 {
		filter["price_satang"] = bson.M{"$gte": picks.MinSatang, "$lte": picks.MaxSatang}
	}
	if len(picks.Exclude) > 0 {
		filter["_id"] = bson.M{"$nin": picks.Exclude}
	}
	if !picks.NotSeller.IsZero() {
		filter["seller_id"] = bson.M{"$ne": picks.NotSeller}
	}
	cursor, err := r.products.Find(ctx, filter, options.Find().
		SetProjection(bson.M{"_id": 1}).
		SetSort(bson.D{
			{Key: "sold_count", Value: -1}, {Key: "rating_average", Value: -1}, {Key: "_id", Value: -1},
		}).
		SetLimit(int64(picks.Limit)))
	if err != nil {
		return nil, err
	}
	var rows []struct {
		ID model.ID `bson:"_id"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	ids := make([]model.ID, len(rows))
	for i, row := range rows {
		ids[i] = row.ID
	}
	return ids, nil
}
