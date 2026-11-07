package repository

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

var _ domain.PaymentWebhookEventRepository = (*PaymentWebhookEventRepository)(nil)

type PaymentWebhookEventRepository struct {
	collection *mongo.Collection
}

func NewPaymentWebhookEventRepository(db *mongo.Database) *PaymentWebhookEventRepository {
	return &PaymentWebhookEventRepository{collection: db.Collection("payment_webhook_events")}
}

func (r *PaymentWebhookEventRepository) Record(
	ctx context.Context,
	event model.PaymentWebhookEvent,
) (bool, error) {
	if event.ReceivedAt.IsZero() {
		event.ReceivedAt = time.Now().UTC()
	}
	_, err := r.collection.InsertOne(ctx, event)
	if mongo.IsDuplicateKeyError(err) {
		return false, nil
	}
	return err == nil, err
}
