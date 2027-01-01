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

var _ domain.ChatAutoReplyRepository = (*ChatAutoReplyRepository)(nil)

// ChatAutoReplyRepository keeps one document per seller, under the seller's id.
type ChatAutoReplyRepository struct {
	replies *mongo.Collection
}

func NewChatAutoReplyRepository(db *mongo.Database) *ChatAutoReplyRepository {
	return &ChatAutoReplyRepository{replies: db.Collection("chat_auto_replies")}
}

func (r *ChatAutoReplyRepository) Get(ctx context.Context, sellerID model.ID) (*model.ChatAutoReply, error) {
	var document struct {
		Enabled bool   `bson:"enabled"`
		Text    string `bson:"text"`
		Opens   string `bson:"opens"`
		Closes  string `bson:"closes"`
	}
	err := r.replies.FindOne(ctx, bson.M{"_id": sellerID}).Decode(&document)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	reply := model.ChatAutoReply(document)
	return &reply, nil
}

func (r *ChatAutoReplyRepository) Save(ctx context.Context, sellerID model.ID, reply model.ChatAutoReply) error {
	_, err := r.replies.UpdateOne(ctx, bson.M{"_id": sellerID},
		bson.M{"$set": bson.M{
			"enabled": reply.Enabled, "text": reply.Text, "opens": reply.Opens, "closes": reply.Closes,
			"updated_at": time.Now().UTC(),
		}},
		options.UpdateOne().SetUpsert(true))
	return err
}
