package repository

import (
	"context"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"

	"ecommerce/backend/internal/domain/model"
)

// ReviewReminderRepository reads the orders waiting for a review reminder.
type ReviewReminderRepository struct {
	orders  *mongo.Collection
	reviews *mongo.Collection
}

func NewReviewReminderRepository(db *mongo.Database) *ReviewReminderRepository {
	return &ReviewReminderRepository{orders: db.Collection("orders"), reviews: db.Collection("reviews")}
}

func (r *ReviewReminderRepository) Due(
	ctx context.Context, deliveredBefore time.Time, limit int,
) ([]model.Order, error) {
	cursor, err := r.orders.Find(ctx,
		bson.M{"review_reminder": model.ReviewReminderWaiting, "delivered_at": bson.M{"$lte": deliveredBefore}},
		options.Find().SetSort(bson.D{{Key: "delivered_at", Value: 1}}).SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	var orders []model.Order
	return orders, cursor.All(ctx, &orders)
}

func (r *ReviewReminderRepository) Reviewed(
	ctx context.Context, customerID model.ID, productIDs []model.ID,
) ([]model.ID, error) {
	var reviewed []model.ID
	err := r.reviews.Distinct(ctx, "product_id", bson.M{
		"customer_id": customerID, "product_id": bson.M{"$in": productIDs},
	}).Decode(&reviewed)
	return reviewed, err
}

func (r *ReviewReminderRepository) MarkDecided(ctx context.Context, orderID model.ID) error {
	_, err := r.orders.UpdateOne(ctx, bson.M{"_id": orderID}, bson.M{"$unset": bson.M{"review_reminder": ""}})
	return err
}
