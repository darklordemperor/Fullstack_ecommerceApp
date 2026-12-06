package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateProductQuestions indexes public product questions: a product's
// list, a seller's inbox (unanswered first) and a customer's open-question
// count per product.
func migrateProductQuestions(ctx context.Context, db *mongo.Database) error {
	questions := db.Collection("product_questions")
	indexes := []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "product_id", Value: 1}, {Key: "created_at", Value: -1}},
			Options: options.Index().SetName("product_question_product_newest"),
		},
		{
			Keys: bson.D{
				{Key: "seller_id", Value: 1}, {Key: "answered_at", Value: 1}, {Key: "created_at", Value: -1},
			},
			Options: options.Index().SetName("product_question_seller_inbox"),
		},
		{
			Keys:    bson.D{{Key: "customer_id", Value: 1}, {Key: "product_id", Value: 1}},
			Options: options.Index().SetName("product_question_asker"),
		},
	}
	if _, err := questions.Indexes().CreateMany(ctx, indexes); err != nil {
		return fmt.Errorf("create product question indexes: %w", err)
	}
	return nil
}
