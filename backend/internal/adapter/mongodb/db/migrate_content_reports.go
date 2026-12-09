package db

import (
	"context"
	"fmt"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// migrateContentReports indexes review and question reports: one per
// reporter and item, the admin queue by status, and a reporter's own
// reports for the data export and account erasure.
func migrateContentReports(ctx context.Context, db *mongo.Database) error {
	_, err := db.Collection("content_reports").Indexes().CreateMany(ctx, []mongo.IndexModel{
		{
			Keys:    bson.D{{Key: "target_type", Value: 1}, {Key: "target_id", Value: 1}, {Key: "reporter_id", Value: 1}},
			Options: options.Index().SetName("content_report_target_reporter").SetUnique(true),
		},
		{Keys: bson.D{{Key: "status", Value: 1}, {Key: "created_at", Value: 1}}, Options: options.Index().SetName("content_report_status_created")},
		{Keys: bson.D{{Key: "reporter_id", Value: 1}, {Key: "created_at", Value: 1}}, Options: options.Index().SetName("content_report_reporter")},
	})
	if err != nil {
		return fmt.Errorf("create content_reports indexes: %w", err)
	}
	return nil
}
