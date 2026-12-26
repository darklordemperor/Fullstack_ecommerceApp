package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateShopNews indexes shop news and the notifications about it, and turns
// the new shop_news preference on for customers who saved theirs before.
func migrateShopNews(ctx context.Context, db *mongo.Database) error {
	if _, err := db.Collection("shop_news").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "seller_id", Value: 1}, {Key: "created_at", Value: -1}},
		Options: options.Index().SetName("shop_news_latest"),
	}); err != nil {
		return fmt.Errorf("create shop news index: %w", err)
	}
	if _, err := db.Collection("notifications").Indexes().CreateOne(ctx, mongo.IndexModel{
		Keys:    bson.D{{Key: "data.news_id", Value: 1}},
		Options: options.Index().SetName("notification_shop_news").SetSparse(true),
	}); err != nil {
		return fmt.Errorf("create shop news notification index: %w", err)
	}
	if _, err := db.Collection("notification_preferences").UpdateMany(ctx,
		bson.M{"shop_news": bson.M{"$exists": false}}, bson.M{"$set": bson.M{"shop_news": true}},
	); err != nil {
		return fmt.Errorf("backfill shop_news preference: %w", err)
	}
	return nil
}
