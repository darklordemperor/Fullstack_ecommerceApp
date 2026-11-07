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

var _ domain.NotificationRepository = (*NotificationRepository)(nil)

type NotificationRepository struct {
	collection *mongo.Collection
}

func NewNotificationRepository(db *mongo.Database) *NotificationRepository {
	return &NotificationRepository{collection: db.Collection("notifications")}
}

func (r *NotificationRepository) CreateMany(
	ctx context.Context,
	notifications []model.AppNotification,
) error {
	if len(notifications) == 0 {
		return nil
	}
	now := time.Now().UTC()
	documents := make([]interface{}, len(notifications))
	for i := range notifications {
		if notifications[i].ID.IsZero() {
			notifications[i].ID = model.NewID()
		}
		if notifications[i].Data == nil {
			notifications[i].Data = map[string]string{}
		}
		notifications[i].CreatedAt = now
		if notifications[i].DedupeKey != "" {
			_, err := r.collection.UpdateOne(
				ctx,
				bson.M{
					"user_id":    notifications[i].UserID,
					"dedupe_key": notifications[i].DedupeKey,
				},
				bson.M{"$setOnInsert": notifications[i]},
				options.UpdateOne().SetUpsert(true),
			)
			if err != nil {
				return err
			}
			documents[i] = nil
			continue
		}
		documents[i] = notifications[i]
	}
	plain := documents[:0]
	for _, document := range documents {
		if document != nil {
			plain = append(plain, document)
		}
	}
	if len(plain) == 0 {
		return nil
	}
	_, err := r.collection.InsertMany(ctx, plain)
	return err
}

func (r *NotificationRepository) List(
	ctx context.Context,
	userID model.ID,
	page, limit int,
	unreadOnly bool,
) (*model.NotificationPage, error) {
	if page < 1 {
		page = 1
	}
	if limit < 1 || limit > 100 {
		limit = 20
	}
	filter := bson.M{"user_id": userID}
	if unreadOnly {
		filter["read_at"] = bson.M{"$exists": false}
	}
	total, err := r.collection.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	unread, err := r.collection.CountDocuments(ctx, bson.M{
		"user_id": userID, "read_at": bson.M{"$exists": false},
	})
	if err != nil {
		return nil, err
	}
	cursor, err := r.collection.Find(
		ctx,
		filter,
		options.Find().
			SetSort(bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}).
			SetSkip(int64((page-1)*limit)).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var notifications []model.AppNotification
	if err := cursor.All(ctx, &notifications); err != nil {
		return nil, err
	}
	if notifications == nil {
		notifications = []model.AppNotification{}
	}
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return &model.NotificationPage{
		Items: notifications,
		Meta: model.PageMeta{
			Page: page, Limit: limit, Total: total, TotalPages: totalPages,
			HasNext: page < totalPages, HasPrevious: page > 1,
		},
		UnreadCount: unread,
	}, nil
}

func (r *NotificationRepository) MarkRead(
	ctx context.Context,
	userID, notificationID model.ID,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": notificationID, "user_id": userID},
		bson.M{"$set": bson.M{"read_at": time.Now().UTC()}},
	)
	return result.MatchedCount == 1, err
}

func (r *NotificationRepository) MarkAllRead(ctx context.Context, userID model.ID) error {
	_, err := r.collection.UpdateMany(
		ctx,
		bson.M{"user_id": userID, "read_at": bson.M{"$exists": false}},
		bson.M{"$set": bson.M{"read_at": time.Now().UTC()}},
	)
	return err
}
