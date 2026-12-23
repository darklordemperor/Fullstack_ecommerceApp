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

var _ domain.ParcelRepository = (*ParcelRepository)(nil)

// ParcelRepository keeps where the parcels of shipped orders are.
type ParcelRepository struct{ orders *mongo.Collection }

func NewParcelRepository(db *mongo.Database) *ParcelRepository {
	return &ParcelRepository{orders: db.Collection("orders")}
}

func (r *ParcelRepository) ClaimShippedParcel(
	ctx context.Context,
	carriers []string,
	checkedBefore time.Time,
) (*model.Order, error) {
	var order model.Order
	err := r.orders.FindOneAndUpdate(ctx,
		bson.M{
			"status":           model.OrderStatusShipped,
			"tracking_carrier": bson.M{"$in": carriers},
			// Also true for a parcel nobody asked about yet.
			"parcel_checked_at": bson.M{"$not": bson.M{"$gt": checkedBefore}},
		},
		bson.M{"$set": bson.M{"parcel_checked_at": time.Now().UTC()}},
		options.FindOneAndUpdate().SetSort(bson.D{{Key: "parcel_checked_at", Value: 1}}),
	).Decode(&order)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &order, nil
}

func (r *ParcelRepository) SaveParcelEvents(ctx context.Context, orderID model.ID, events []model.ParcelEvent) error {
	_, err := r.orders.UpdateOne(ctx,
		bson.M{"_id": orderID, "status": model.OrderStatusShipped},
		bson.M{"$set": bson.M{"parcel_events": events, "updated_at": time.Now().UTC()}},
	)
	return err
}
