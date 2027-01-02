package repository

import (
	"context"
	"errors"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

var _ domain.CheckoutRequestRepository = (*CheckoutRequestRepository)(nil)
var _ domain.CheckoutStatusRepository = (*CheckoutRequestRepository)(nil)

type CheckoutRequestRepository struct {
	collection *mongo.Collection
}

func NewCheckoutRequestRepository(db *mongo.Database) *CheckoutRequestRepository {
	return &CheckoutRequestRepository{collection: db.Collection("checkout_requests")}
}

func (r *CheckoutRequestRepository) Find(
	ctx context.Context,
	userID model.ID,
	key string,
) (*model.CheckoutRequest, error) {
	var request model.CheckoutRequest
	err := r.collection.FindOne(ctx, bson.M{"user_id": userID, "key": key}).Decode(&request)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &request, err
}

func (r *CheckoutRequestRepository) Create(
	ctx context.Context,
	request *model.CheckoutRequest,
) error {
	if request.ID.IsZero() {
		request.ID = model.NewID()
	}
	now := time.Now().UTC()
	request.CreatedAt = now
	request.UpdatedAt = now
	_, err := r.collection.InsertOne(ctx, request)
	return err
}

func (r *CheckoutRequestRepository) FindByID(
	ctx context.Context,
	id model.ID,
) (*model.CheckoutRequest, error) {
	var request model.CheckoutRequest
	err := r.collection.FindOne(ctx, bson.M{"_id": id}).Decode(&request)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &request, err
}

func (r *CheckoutRequestRepository) FindByOrder(
	ctx context.Context,
	customerID, orderID model.ID,
) (*model.CheckoutRequest, error) {
	var request model.CheckoutRequest
	err := r.collection.FindOne(ctx, bson.M{
		"user_id":   customerID,
		"order_ids": orderID,
	}).Decode(&request)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &request, err
}

// AddOrder puts an order split from orderID into that order's checkout.
func (r *CheckoutRequestRepository) AddOrder(ctx context.Context, customerID, orderID, added model.ID) error {
	_, err := r.collection.UpdateOne(ctx,
		bson.M{"user_id": customerID, "order_ids": orderID},
		bson.M{"$addToSet": bson.M{"order_ids": added}, "$set": bson.M{"updated_at": time.Now().UTC()}},
	)
	return err
}

func (r *CheckoutRequestRepository) FindByPaymentReference(
	ctx context.Context,
	reference string,
) (*model.CheckoutRequest, error) {
	var request model.CheckoutRequest
	err := r.collection.FindOne(ctx, bson.M{"payment_reference": reference}).Decode(&request)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &request, err
}

func (r *CheckoutRequestRepository) SetPayment(
	ctx context.Context,
	id model.ID,
	provider, reference, clientSecret, status string,
) error {
	_, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{"$set": bson.M{
		"payment_provider": provider, "payment_reference": reference,
		"payment_client_secret": clientSecret, "payment_status": status,
		"updated_at": time.Now().UTC(),
	}})
	return err
}

func (r *CheckoutRequestRepository) SetPaymentStatus(
	ctx context.Context,
	id model.ID,
	status string,
) error {
	_, err := r.collection.UpdateOne(ctx, bson.M{"_id": id}, bson.M{"$set": bson.M{
		"payment_status": status, "updated_at": time.Now().UTC(),
	}})
	return err
}

func (r *CheckoutRequestRepository) TransitionPaymentStatus(
	ctx context.Context,
	id model.ID,
	from, to string,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": id, "payment_status": from},
		bson.M{"$set": bson.M{
			"payment_status": to,
			"updated_at":     time.Now().UTC(),
		}},
	)
	return result.ModifiedCount == 1, err
}
