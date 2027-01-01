package repository

import (
	"context"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"

	"ecommerce/backend/internal/domain/model"
)

// ShipAlertRepository reads the orders whose shop or customer is to be told
// that they are not on their way.
type ShipAlertRepository struct {
	orders *mongo.Collection
}

func NewShipAlertRepository(db *mongo.Database) *ShipAlertRepository {
	return &ShipAlertRepository{orders: db.Collection("orders")}
}

// Due returns orders with this alert that should be shipped until day and were
// placed before the given time, the longest waiting first.
func (r *ShipAlertRepository) Due(
	ctx context.Context, alert, day string, placedBefore time.Time, limit int,
) ([]model.Order, error) {
	cursor, err := r.orders.Find(ctx,
		bson.M{"ship_alert": alert, "ship_by": bson.M{"$lte": day}, "created_at": bson.M{"$lt": placedBefore}},
		options.Find().SetSort(bson.D{{Key: "ship_by", Value: 1}}).SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	var orders []model.Order
	return orders, cursor.All(ctx, &orders)
}

// CountDue counts a shop's orders that it still has to ship until day.
func (r *ShipAlertRepository) CountDue(ctx context.Context, sellerID model.ID, day string) (int64, error) {
	return r.orders.CountDocuments(ctx, bson.M{
		"seller_id": sellerID, "payment_status": model.PaymentStatusPaid, "ship_by": bson.M{"$lte": day},
		"status": bson.M{"$in": bson.A{model.OrderStatusPaid, model.OrderStatusProcessing}},
	})
}

// SetNext says who is told next about these orders; nobody when next is empty.
func (r *ShipAlertRepository) SetNext(ctx context.Context, orderIDs []model.ID, next string) error {
	update := bson.M{"$set": bson.M{"ship_alert": next}}
	if next == "" {
		update = bson.M{"$unset": bson.M{"ship_alert": ""}}
	}
	_, err := r.orders.UpdateMany(ctx, bson.M{"_id": bson.M{"$in": orderIDs}}, update)
	return err
}
