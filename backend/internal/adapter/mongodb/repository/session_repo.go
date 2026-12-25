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

var _ domain.SessionRepository = (*SessionRepository)(nil)

// maxListedSessions bounds the list of an account that signs in by script.
const maxListedSessions = 200

// SessionRepository reads sessions from the refresh tokens: a session's
// tokens replace each other, so one of them is not revoked.
type SessionRepository struct {
	tokens *mongo.Collection
	pushes *mongo.Collection
	users  *mongo.Collection
}

func NewSessionRepository(db *mongo.Database) *SessionRepository {
	return &SessionRepository{
		tokens: db.Collection("refresh_tokens"), pushes: db.Collection("push_tokens"), users: db.Collection("users"),
	}
}

func (r *SessionRepository) Active(ctx context.Context, userID model.ID, now time.Time) ([]model.Session, error) {
	cursor, err := r.tokens.Find(ctx,
		bson.M{"user_id": userID, "revoked": false, "expires_at": bson.M{"$gt": now}},
		options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}}).SetLimit(maxListedSessions))
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var tokens []model.RefreshToken
	if err := cursor.All(ctx, &tokens); err != nil {
		return nil, err
	}
	sessions := make([]model.Session, 0, len(tokens))
	listed := make(map[model.ID]bool, len(tokens))
	for _, token := range tokens {
		// Two renewals at the same moment can leave a session two tokens.
		if session := token.Session(); !listed[session.ID] {
			listed[session.ID] = true
			sessions = append(sessions, session)
		}
	}
	return sessions, nil
}

func (r *SessionRepository) End(
	ctx context.Context, userID model.ID, sessionIDs []model.ID, now, forgetBefore time.Time,
) error {
	in := bson.M{"$in": sessionIDs}
	// Deleted, not revoked: the device will present its token again, and a
	// revoked one counts as stolen and would sign out every session.
	if _, err := r.tokens.DeleteMany(ctx,
		bson.M{"user_id": userID, "$or": bson.A{bson.M{"session_id": in}, bson.M{"_id": in}}}); err != nil {
		return err
	}
	if _, err := r.pushes.DeleteMany(ctx, bson.M{"user_id": userID, "session_id": in}); err != nil {
		return err
	}
	ended := make(bson.A, 0, len(sessionIDs))
	for _, id := range sessionIDs {
		ended = append(ended, bson.M{"id": id, "at": now})
	}
	remembered := bson.M{"$filter": bson.M{
		"input": bson.M{"$ifNull": bson.A{"$ended_sessions", bson.A{}}},
		"cond":  bson.M{"$gt": bson.A{"$$this.at", forgetBefore}},
	}}
	_, err := r.users.UpdateOne(ctx, bson.M{"_id": userID}, mongo.Pipeline{{{Key: "$set", Value: bson.M{
		"ended_sessions": bson.M{"$slice": bson.A{
			bson.M{"$concatArrays": bson.A{remembered, ended}}, -maxListedSessions,
		}},
	}}}})
	return err
}

func (r *SessionRepository) ForgetPushDevices(ctx context.Context, userID, keep model.ID) error {
	_, err := r.pushes.DeleteMany(ctx, bson.M{"user_id": userID, "session_id": bson.M{"$ne": keep}})
	return err
}

func (r *SessionRepository) KnownDevices(ctx context.Context, userID model.ID) ([]model.KnownDevice, error) {
	var user struct {
		KnownDevices []model.KnownDevice `bson:"known_devices"`
	}
	err := r.users.FindOne(ctx, bson.M{"_id": userID},
		options.FindOne().SetProjection(bson.M{"known_devices": 1})).Decode(&user)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return user.KnownDevices, err
}

func (r *SessionRepository) SaveKnownDevices(ctx context.Context, userID model.ID, devices []model.KnownDevice) error {
	_, err := r.users.UpdateOne(ctx, bson.M{"_id": userID}, bson.M{"$set": bson.M{"known_devices": devices}})
	return err
}
