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

var (
	_ domain.PushTokenRepository              = (*PushTokenRepository)(nil)
	_ domain.NotificationPreferenceRepository = (*NotificationPreferenceRepository)(nil)
)

// PushTokenRepository keeps one document per device token in push_tokens.
type PushTokenRepository struct {
	tokens *mongo.Collection
}

func NewPushTokenRepository(db *mongo.Database) *PushTokenRepository {
	return &PushTokenRepository{tokens: db.Collection("push_tokens")}
}

// Save upserts by token: a device that signs in to another account moves
// to it, so the previous account stops receiving its pushes.
func (r *PushTokenRepository) Save(ctx context.Context, token *model.PushToken) error {
	now := time.Now().UTC()
	_, err := r.tokens.UpdateOne(ctx, bson.M{"token": token.Token},
		bson.M{
			"$set": bson.M{
				"user_id": token.UserID, "platform": token.Platform, "kind": token.Kind, "updated_at": now,
				"session_id": token.SessionID,
			},
			"$setOnInsert": bson.M{"_id": model.NewID(), "created_at": now},
		},
		options.UpdateOne().SetUpsert(true),
	)
	if err != nil {
		return err
	}
	return r.pruneOlder(ctx, token.UserID)
}

// pruneOlder keeps a user's newest MaxPushTokensPerUser devices, the ones
// pushes are sent to, so registrations cannot pile up without limit.
func (r *PushTokenRepository) pruneOlder(ctx context.Context, userID model.ID) error {
	cursor, err := r.tokens.Find(ctx, bson.M{"user_id": userID},
		options.Find().SetSort(bson.D{{Key: "updated_at", Value: -1}}).
			SetSkip(model.MaxPushTokensPerUser).SetProjection(bson.M{"_id": 1}))
	if err != nil {
		return err
	}
	var stale []struct {
		ID model.ID `bson:"_id"`
	}
	if err := cursor.All(ctx, &stale); err != nil {
		return err
	}
	if len(stale) == 0 {
		return nil
	}
	ids := make([]model.ID, 0, len(stale))
	for _, row := range stale {
		ids = append(ids, row.ID)
	}
	_, err = r.tokens.DeleteMany(ctx, bson.M{"_id": bson.M{"$in": ids}})
	return err
}

func (r *PushTokenRepository) Delete(ctx context.Context, userID model.ID, token string) error {
	_, err := r.tokens.DeleteOne(ctx, bson.M{"user_id": userID, "token": token})
	return err
}

func (r *PushTokenRepository) DeleteToken(ctx context.Context, token string) error {
	_, err := r.tokens.DeleteOne(ctx, bson.M{"token": token})
	return err
}

func (r *PushTokenRepository) ListByUser(ctx context.Context, userID model.ID) ([]model.PushToken, error) {
	cursor, err := r.tokens.Find(ctx, bson.M{"user_id": userID},
		options.Find().SetSort(bson.D{{Key: "updated_at", Value: -1}}).SetLimit(model.MaxPushTokensPerUser))
	if err != nil {
		return nil, err
	}
	tokens := []model.PushToken{}
	if err := cursor.All(ctx, &tokens); err != nil {
		return nil, err
	}
	return tokens, nil
}

// NotificationPreferenceRepository keeps one document per customer who
// changed a push category, in notification_preferences.
type NotificationPreferenceRepository struct {
	preferences *mongo.Collection
}

func NewNotificationPreferenceRepository(db *mongo.Database) *NotificationPreferenceRepository {
	return &NotificationPreferenceRepository{preferences: db.Collection("notification_preferences")}
}

type notificationPreferencesDocument struct {
	Orders          bool `bson:"orders"`
	StockAlerts     bool `bson:"stock_alerts"`
	Questions       bool `bson:"questions"`
	Shops           bool `bson:"shops"`
	WishlistDeals   bool `bson:"wishlist_deals"`
	OrderEmails     bool `bson:"order_emails"`
	ReviewReminders bool `bson:"review_reminders"`
	ShopNews        bool `bson:"shop_news"`
	CartReminders   bool `bson:"cart_reminders"`
	ExpiryReminders bool `bson:"expiry_reminders"`
}

func (r *NotificationPreferenceRepository) Get(
	ctx context.Context,
	userID model.ID,
) (model.NotificationPreferences, error) {
	var stored notificationPreferencesDocument
	err := r.preferences.FindOne(ctx, bson.M{"user_id": userID}).Decode(&stored)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return model.DefaultNotificationPreferences(), nil
	}
	if err != nil {
		return model.NotificationPreferences{}, err
	}
	return model.NotificationPreferences(stored), nil
}

func (r *NotificationPreferenceRepository) Save(
	ctx context.Context,
	userID model.ID,
	prefs model.NotificationPreferences,
) error {
	_, err := r.preferences.UpdateOne(ctx, bson.M{"user_id": userID},
		bson.M{"$set": bson.M{
			"orders": prefs.Orders, "stock_alerts": prefs.StockAlerts,
			"questions": prefs.Questions, "shops": prefs.Shops,
			"wishlist_deals": prefs.WishlistDeals, "order_emails": prefs.OrderEmails,
			"review_reminders": prefs.ReviewReminders, "shop_news": prefs.ShopNews,
			"cart_reminders": prefs.CartReminders, "expiry_reminders": prefs.ExpiryReminders,
			"updated_at": time.Now().UTC(),
		}},
		options.UpdateOne().SetUpsert(true),
	)
	return err
}

// ShopNewsOff says which of these customers do not want shop news.
func (r *NotificationPreferenceRepository) ShopNewsOff(
	ctx context.Context, userIDs []model.ID,
) (map[model.ID]bool, error) {
	cursor, err := r.preferences.Find(ctx, bson.M{"user_id": bson.M{"$in": userIDs}, "shop_news": false},
		options.Find().SetProjection(bson.M{"user_id": 1}))
	if err != nil {
		return nil, err
	}
	var stored []struct {
		UserID model.ID `bson:"user_id"`
	}
	if err := cursor.All(ctx, &stored); err != nil {
		return nil, err
	}
	off := make(map[model.ID]bool, len(stored))
	for _, preference := range stored {
		off[preference.UserID] = true
	}
	return off, nil
}
