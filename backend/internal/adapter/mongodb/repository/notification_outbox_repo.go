package repository

import (
	"context"
	"errors"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.NotificationOutboxRepository = (*NotificationOutboxRepository)(nil)

type NotificationOutboxRepository struct {
	events *mongo.Collection
}

func NewNotificationOutboxRepository(db *mongo.Database) *NotificationOutboxRepository {
	return &NotificationOutboxRepository{
		events: db.Collection("notification_outbox"),
	}
}

func (r *NotificationOutboxRepository) Enqueue(
	ctx context.Context,
	event *model.NotificationOutboxEvent,
) error {
	if event == nil || strings.TrimSpace(event.EventKey) == "" ||
		event.SellerID.IsZero() {
		return errors.New("invalid notification outbox event")
	}
	now := time.Now().UTC()
	if event.ID.IsZero() {
		event.ID = model.NewID()
	}
	if event.AvailableAt.IsZero() {
		event.AvailableAt = now
	}
	event.Status = model.NotificationOutboxPending
	event.Attempts = 0
	event.CreatedAt = now
	event.UpdatedAt = now
	if event.Data == nil {
		event.Data = map[string]string{}
	}
	_, err := r.events.InsertOne(ctx, event)
	if mongo.IsDuplicateKeyError(err) {
		return nil
	}
	return err
}

func (r *NotificationOutboxRepository) Claim(
	ctx context.Context,
	workerID string,
	lease time.Duration,
) (*model.NotificationOutboxEvent, error) {
	now := time.Now().UTC()
	leaseUntil := now.Add(lease)
	var event model.NotificationOutboxEvent
	err := r.events.FindOneAndUpdate(
		ctx,
		bson.M{
			"available_at": bson.M{"$lte": now},
			"$or": bson.A{
				bson.M{"status": bson.M{"$in": bson.A{
					model.NotificationOutboxPending,
					model.NotificationOutboxFailed,
				}}},
				bson.M{
					"status":      model.NotificationOutboxProcessing,
					"lease_until": bson.M{"$lte": now},
				},
			},
		},
		bson.M{
			"$set": bson.M{
				"status":      model.NotificationOutboxProcessing,
				"worker_id":   workerID,
				"lease_until": leaseUntil,
				"updated_at":  now,
			},
			"$inc": bson.M{"attempts": 1},
		},
		options.FindOneAndUpdate().
			SetSort(bson.D{{Key: "available_at", Value: 1}, {Key: "_id", Value: 1}}).
			SetReturnDocument(options.After),
	).Decode(&event)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &event, err
}

func (r *NotificationOutboxRepository) Complete(
	ctx context.Context,
	eventID model.ID,
	workerID string,
) error {
	_, err := r.events.UpdateOne(
		ctx,
		bson.M{
			"_id":       eventID,
			"status":    model.NotificationOutboxProcessing,
			"worker_id": workerID,
		},
		bson.M{
			"$set": bson.M{
				"status":     model.NotificationOutboxCompleted,
				"updated_at": time.Now().UTC(),
			},
			"$unset": bson.M{"lease_until": "", "worker_id": "", "last_error": ""},
		},
	)
	return err
}

func (r *NotificationOutboxRepository) Fail(
	ctx context.Context,
	eventID model.ID,
	workerID, reason string,
	retryAt time.Time,
) error {
	if len(reason) > 500 {
		reason = reason[:500]
	}
	_, err := r.events.UpdateOne(
		ctx,
		bson.M{
			"_id":       eventID,
			"status":    model.NotificationOutboxProcessing,
			"worker_id": workerID,
		},
		bson.M{
			"$set": bson.M{
				"status":       model.NotificationOutboxFailed,
				"available_at": retryAt.UTC(),
				"last_error":   reason,
				"updated_at":   time.Now().UTC(),
			},
			"$unset": bson.M{"lease_until": "", "worker_id": ""},
		},
	)
	return err
}
