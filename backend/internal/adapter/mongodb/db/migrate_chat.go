package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateChat indexes customer-shop chats: one conversation per customer and
// shop, each side's inbox by latest activity, and a conversation's messages
// in order.
func migrateChat(ctx context.Context, db *mongo.Database) error {
	_, err := db.Collection("conversations").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "customer_id", Value: 1}, {Key: "seller_id", Value: 1}},
			Options: options.Index().SetName("conversation_customer_seller").SetUnique(true),
		},
		{
			Keys:    bson.D{{Key: "customer_id", Value: 1}, {Key: "last_message_at", Value: -1}},
			Options: options.Index().SetName("conversation_customer_recent"),
		},
		{
			Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "last_message_at", Value: -1}},
			Options: options.Index().SetName("conversation_seller_recent"),
		},
	})
	if err != nil {
		return fmt.Errorf("create conversations indexes: %w", err)
	}
	_, err = db.Collection("chat_messages").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "conversation_id", Value: 1}, {Key: "_id", Value: -1}},
		Options: options.Index().SetName("chat_message_conversation"),
	})
	if err != nil {
		return fmt.Errorf("create chat_messages indexes: %w", err)
	}
	return nil
}
