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
	// An insert that meets the same key would end the transaction it runs in.
	_, err := r.events.UpdateOne(ctx,
		bson.M{"event_key": event.EventKey}, bson.M{"$setOnInsert": event}, options.UpdateOne().SetUpsert(true))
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

func (r *NotificationOutboxRepository) DeadLetter(
	ctx context.Context,
	eventID model.ID,
	workerID, reason string,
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
				"status":     model.NotificationOutboxDead,
				"last_error": reason,
				"updated_at": time.Now().UTC(),
			},
			"$unset": bson.M{"lease_until": "", "worker_id": ""},
		},
	)
	return err
}

var _ domain.NotificationOutboxAdminRepository = (*NotificationOutboxRepository)(nil)

func (r *NotificationOutboxRepository) PageByStatus(
	ctx context.Context,
	status string,
	page model.PageRequest,
) (*model.AdminOutboxEventPage, error) {
	filter := bson.M{"status": status}
	total, err := r.events.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	cursor, err := r.events.Find(ctx, filter, options.Find().
		SetSort(bson.D{{Key: "updated_at", Value: -1}, {Key: "_id", Value: -1}}).
		SetSkip(page.Skip()).
		SetLimit(int64(page.Limit)).
		SetProjection(bson.M{"title": 0, "body": 0, "data": 0}))
	if err != nil {
		return nil, err
	}
	var events []model.NotificationOutboxEvent
	if err := cursor.All(ctx, &events); err != nil {
		return nil, err
	}
	items := make([]model.AdminOutboxEvent, 0, len(events))
	for _, event := range events {
		items = append(items, model.AdminOutboxEvent{
			ID: event.ID, EventKey: event.EventKey, SellerID: event.SellerID,
			Type: event.Type, Status: event.Status, Attempts: event.Attempts,
			LastError: event.LastError, CreatedAt: event.CreatedAt, UpdatedAt: event.UpdatedAt,
		})
	}
	return &model.AdminOutboxEventPage{Items: items, Meta: model.NewPageMeta(page, total)}, nil
}

func (r *NotificationOutboxRepository) Replay(ctx context.Context, eventID model.ID) (bool, error) {
	now := time.Now().UTC()
	result, err := r.events.UpdateOne(
		ctx,
		bson.M{"_id": eventID, "status": bson.M{"$in": bson.A{
			model.NotificationOutboxDead, model.NotificationOutboxFailed,
		}}},
		bson.M{
			"$set": bson.M{
				"status": model.NotificationOutboxPending, "attempts": 0,
				"available_at": now, "updated_at": now,
			},
			"$unset": bson.M{"last_error": ""},
		},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}
