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

var _ domain.QuickReplyRepository = (*QuickReplyRepository)(nil)

// QuickReplyRepository keeps one document per seller, under the seller's id.
type QuickReplyRepository struct {
	replies *mongo.Collection
}

func NewQuickReplyRepository(db *mongo.Database) *QuickReplyRepository {
	return &QuickReplyRepository{replies: db.Collection("quick_replies")}
}

func (r *QuickReplyRepository) Get(ctx context.Context, sellerID model.ID) ([]string, error) {
	var document struct {
		Texts []string `bson:"texts"`
	}
	err := r.replies.FindOne(ctx, bson.M{"_id": sellerID}).Decode(&document)
	if errors.Is(err, mongo.ErrNoDocuments) || (err == nil && document.Texts == nil) {
		return []string{}, nil
	}
	return document.Texts, err
}

func (r *QuickReplyRepository) Save(ctx context.Context, sellerID model.ID, texts []string) error {
	_, err := r.replies.UpdateOne(ctx, bson.M{"_id": sellerID},
		bson.M{"$set": bson.M{"texts": texts, "updated_at": time.Now().UTC()}},
		options.UpdateOne().SetUpsert(true))
	return err
}
