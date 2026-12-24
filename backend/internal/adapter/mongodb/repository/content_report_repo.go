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

var _ domain.ContentReportRepository = (*ContentReportRepository)(nil)

// ContentReportRepository keeps content_reports: one document per reporter
// and item (unique index), resolved together per item.
type ContentReportRepository struct {
	reports *mongo.Collection
}

func NewContentReportRepository(db *mongo.Database) *ContentReportRepository {
	return &ContentReportRepository{reports: db.Collection("content_reports")}
}

func (r *ContentReportRepository) Create(ctx context.Context, report *model.ContentReport) (bool, error) {
	report.ID = model.NewID()
	_, err := r.reports.InsertOne(ctx, report)
	if mongo.IsDuplicateKeyError(err) {
		return false, nil
	}
	return err == nil, err
}

func (r *ContentReportRepository) Queue(
	ctx context.Context,
	filter model.ReportQueueFilter,
	page model.PageRequest,
) ([]model.ReportGroup, model.PageMeta, error) {
	match := bson.M{"status": filter.Status}
	if filter.TargetType != "" {
		match["target_type"] = filter.TargetType
	}
	cursor, err := r.reports.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: match}},
		// Oldest first so the pushed notes end with the latest.
		bson.D{{Key: "$sort", Value: bson.D{{Key: "created_at", Value: 1}, {Key: "_id", Value: 1}}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":        bson.M{"type": "$target_type", "id": "$target_id"},
			"product_id": bson.M{"$first": "$product_id"},
			"count":      bson.M{"$sum": 1},
			"reasons":    bson.M{"$push": "$reason"},
			"notes":      bson.M{"$push": "$note"},
			"first":      bson.M{"$min": "$created_at"},
			"last":       bson.M{"$max": "$created_at"},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{
			{Key: "count", Value: -1}, {Key: "last", Value: -1}, {Key: "_id.id", Value: 1},
		}}},
		bson.D{{Key: "$facet", Value: bson.M{
			"items": bson.A{
				bson.M{"$skip": page.Skip()},
				bson.M{"$limit": page.Limit},
			},
			"total": bson.A{bson.M{"$count": "n"}},
		}}},
	})
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	defer cursor.Close(ctx)
	var facets []struct {
		Items []struct {
			Key struct {
				Type string   `bson:"type"`
				ID   model.ID `bson:"id"`
			} `bson:"_id"`
			ProductID model.ID  `bson:"product_id"`
			Count     int64     `bson:"count"`
			Reasons   []string  `bson:"reasons"`
			Notes     []string  `bson:"notes"`
			First     time.Time `bson:"first"`
			Last      time.Time `bson:"last"`
		} `bson:"items"`
		Total []struct {
			N int64 `bson:"n"`
		} `bson:"total"`
	}
	if err := cursor.All(ctx, &facets); err != nil {
		return nil, model.PageMeta{}, err
	}
	groups := []model.ReportGroup{}
	var total int64
	if len(facets) > 0 {
		if len(facets[0].Total) > 0 {
			total = facets[0].Total[0].N
		}
		for _, item := range facets[0].Items {
			reasons := map[string]int64{}
			for _, reason := range item.Reasons {
				reasons[reason]++
			}
			notes := []string{}
			for i := len(item.Notes) - 1; i >= 0 && len(notes) < model.ReportQueueNotes; i-- {
				if item.Notes[i] != "" {
					notes = append(notes, item.Notes[i])
				}
			}
			groups = append(groups, model.ReportGroup{
				TargetType: item.Key.Type, TargetID: item.Key.ID, ProductID: item.ProductID,
				Count: item.Count, Reasons: reasons, Notes: notes,
				FirstReportedAt: item.First, LastReportedAt: item.Last,
			})
		}
	}
	return groups, model.NewPageMeta(page, total), nil
}

func (r *ContentReportRepository) Resolve(
	ctx context.Context,
	targetType string,
	targetID model.ID,
	status string,
	admin model.ID,
	at time.Time,
) (int64, error) {
	result, err := r.reports.UpdateMany(ctx,
		bson.M{"target_type": targetType, "target_id": targetID, "status": model.ReportStatusOpen},
		bson.M{"$set": bson.M{"status": status, "resolved_at": at, "resolved_by": admin}},
	)
	if err != nil {
		return 0, err
	}
	return result.ModifiedCount, nil
}

func (r *ContentReportRepository) ByReporter(ctx context.Context, reporterID model.ID) ([]model.ContentReport, error) {
	cursor, err := r.reports.Find(ctx, bson.M{"reporter_id": reporterID},
		options.Find().SetSort(bson.D{{Key: "created_at", Value: 1}, {Key: "_id", Value: 1}}))
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	reports := []model.ContentReport{}
	if err := cursor.All(ctx, &reports); err != nil {
		return nil, err
	}
	return reports, nil
}

// FindReview returns nil when the review does not exist.
func (r *EngagementRepository) FindReview(ctx context.Context, id model.ID) (*model.Review, error) {
	var review model.Review
	err := r.reviews.FindOne(ctx, bson.M{"_id": id}).Decode(&review)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &review, nil
}

func (r *EngagementRepository) DeleteReview(ctx context.Context, id model.ID) (bool, error) {
	result, err := r.reviews.DeleteOne(ctx, bson.M{"_id": id})
	if err != nil {
		return false, err
	}
	if _, err := r.votes.DeleteMany(ctx, bson.M{"review_id": id}); err != nil {
		return false, err
	}
	return result.DeletedCount == 1, nil
}

func (r *EngagementRepository) RemoveReviewPhoto(ctx context.Context, id model.ID, url string) (bool, error) {
	result, err := r.reviews.UpdateOne(ctx,
		bson.M{"_id": id, "photos.url": url},
		bson.M{
			"$pull": bson.M{"photos": bson.M{"url": url}},
			"$set":  bson.M{"updated_at": time.Now().UTC()},
		},
	)
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == 1, nil
}
