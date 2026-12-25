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

var _ domain.EngagementRepository = (*EngagementRepository)(nil)

type EngagementRepository struct {
	wishlists *mongo.Collection
	recent    *mongo.Collection
	reviews   *mongo.Collection
	votes     *mongo.Collection
}

func NewEngagementRepository(db *mongo.Database) *EngagementRepository {
	return &EngagementRepository{
		wishlists: db.Collection("wishlists"),
		recent:    db.Collection("recently_viewed"),
		reviews:   db.Collection("reviews"),
		votes:     db.Collection("review_votes"),
	}
}

func (r *EngagementRepository) AddWishlist(
	ctx context.Context,
	entry *model.WishlistEntry,
) (bool, error) {
	entry.ID = model.NewID()
	entry.CreatedAt = time.Now().UTC()
	_, err := r.wishlists.InsertOne(ctx, entry)
	if mongo.IsDuplicateKeyError(err) {
		return false, nil
	}
	return err == nil, err
}

func (r *EngagementRepository) RemoveWishlist(
	ctx context.Context,
	userID, productID model.ID,
) (bool, error) {
	result, err := r.wishlists.DeleteOne(ctx, bson.M{
		"user_id": userID, "product_id": productID,
	})
	return result.DeletedCount == 1, err
}

func (r *EngagementRepository) IsWishlisted(
	ctx context.Context,
	userID, productID model.ID,
) (bool, error) {
	err := r.wishlists.FindOne(ctx, bson.M{
		"user_id": userID, "product_id": productID,
	}).Err()
	if errors.Is(err, mongo.ErrNoDocuments) {
		return false, nil
	}
	return err == nil, err
}

func (r *EngagementRepository) WishlistProductIDs(
	ctx context.Context,
	userID model.ID,
	limit int,
) ([]model.ID, error) {
	return productIDs(
		ctx,
		r.wishlists,
		bson.M{"user_id": userID},
		"created_at",
		limit,
	)
}

func (r *EngagementRepository) RecordView(
	ctx context.Context,
	entry *model.RecentlyViewedEntry,
) (bool, error) {
	now := time.Now().UTC()
	result, err := r.recent.UpdateOne(
		ctx,
		bson.M{"user_id": entry.UserID, "product_id": entry.ProductID},
		bson.M{
			"$set": bson.M{"updated_at": now},
			"$setOnInsert": bson.M{
				"_id": model.NewID(), "created_at": now,
				"user_id": entry.UserID, "product_id": entry.ProductID,
			},
			"$inc": bson.M{"view_count": 1},
		},
		options.UpdateOne().SetUpsert(true),
	)
	return result.UpsertedCount == 1, err
}

func (r *EngagementRepository) RecentProductIDs(
	ctx context.Context,
	userID model.ID,
	limit int,
) ([]model.ID, error) {
	return productIDs(
		ctx,
		r.recent,
		bson.M{"user_id": userID},
		"updated_at",
		limit,
	)
}

func productIDs(
	ctx context.Context,
	collection *mongo.Collection,
	filter bson.M,
	sortField string,
	limit int,
) ([]model.ID, error) {
	if limit < 1 || limit > 100 {
		limit = 20
	}
	cursor, err := collection.Find(
		ctx,
		filter,
		options.Find().
			SetProjection(bson.M{"product_id": 1}).
			SetSort(bson.D{{Key: sortField, Value: -1}}).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var entries []struct {
		ProductID model.ID `bson:"product_id"`
	}
	if err := cursor.All(ctx, &entries); err != nil {
		return nil, err
	}
	ids := make([]model.ID, 0, len(entries))
	for _, entry := range entries {
		ids = append(ids, entry.ProductID)
	}
	return ids, nil
}

func (r *EngagementRepository) UpsertReview(ctx context.Context, review *model.Review) error {
	now := time.Now().UTC()
	review.UpdatedAt = now
	if review.ID.IsZero() {
		review.ID = model.NewID()
	}
	_, err := r.reviews.UpdateOne(
		ctx,
		bson.M{"product_id": review.ProductID, "customer_id": review.CustomerID},
		bson.M{
			"$set": bson.M{
				"customer_name": review.CustomerName,
				"rating":        review.Rating, "title": review.Title, "body": review.Body,
				"photos":            reviewPhotos(review.Photos),
				"verified_purchase": true, "updated_at": now,
			},
			"$setOnInsert": bson.M{
				"_id": review.ID, "product_id": review.ProductID,
				"customer_id": review.CustomerID, "seller_id": review.SellerID, "created_at": now,
				"helpful_count": int64(0),
			},
		},
		options.UpdateOne().SetUpsert(true),
	)
	return err
}

func (r *EngagementRepository) ReviewPage(
	ctx context.Context,
	productID model.ID,
	query model.ReviewQuery,
) (*model.ReviewPage, error) {
	page, limit := query.Page, query.Limit
	if page < 1 {
		page = 1
	}
	if limit < 1 || limit > 50 {
		limit = 20
	}
	filter := bson.M{"product_id": productID}
	if query.Rating > 0 {
		filter["rating"] = query.Rating
	}
	if query.WithPhotos {
		filter["photos.0"] = bson.M{"$exists": true}
	}
	total, err := r.reviews.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	order := bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}
	if query.Sort == model.ReviewSortHelpful {
		order = append(bson.D{{Key: "helpful_count", Value: -1}}, order...)
	}
	cursor, err := r.reviews.Find(
		ctx,
		filter,
		options.Find().
			SetSort(order).
			SetSkip(int64((page-1)*limit)).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var reviews []model.Review
	if err := cursor.All(ctx, &reviews); err != nil {
		return nil, err
	}
	if reviews == nil {
		reviews = []model.Review{}
	}
	summary, err := r.ReviewSummary(ctx, productID)
	if err != nil {
		return nil, err
	}
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return &model.ReviewPage{
		Items: reviews,
		Meta: model.PageMeta{
			Page: page, Limit: limit, Total: total, TotalPages: totalPages,
			HasNext: page < totalPages, HasPrevious: page > 1,
		},
		Summary: summary,
	}, nil
}

func (r *EngagementRepository) ReviewSummary(
	ctx context.Context,
	productID model.ID,
) (model.ReviewSummary, error) {
	starCount := func(star int) bson.M {
		return bson.M{"$sum": bson.M{"$cond": bson.A{bson.M{"$eq": bson.A{"$rating", star}}, 1, 0}}}
	}
	cursor, err := r.reviews.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{"product_id": productID}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id": nil, "average": bson.M{"$avg": "$rating"}, "count": bson.M{"$sum": 1},
			"star1": starCount(1), "star2": starCount(2), "star3": starCount(3),
			"star4": starCount(4), "star5": starCount(5),
			"with_photos": bson.M{"$sum": bson.M{"$cond": bson.A{
				bson.M{"$gt": bson.A{bson.M{"$size": bson.M{"$ifNull": bson.A{"$photos", bson.A{}}}}, 0}}, 1, 0,
			}}},
		}}},
	})
	if err != nil {
		return model.ReviewSummary{}, err
	}
	defer cursor.Close(ctx)
	var rows []struct {
		Average    float64 `bson:"average"`
		Count      int64   `bson:"count"`
		WithPhotos int64   `bson:"with_photos"`
		Star1      int64   `bson:"star1"`
		Star2      int64   `bson:"star2"`
		Star3      int64   `bson:"star3"`
		Star4      int64   `bson:"star4"`
		Star5      int64   `bson:"star5"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return model.ReviewSummary{}, err
	}
	if len(rows) == 0 {
		return model.ReviewSummary{Stars: map[string]int64{"1": 0, "2": 0, "3": 0, "4": 0, "5": 0}}, nil
	}
	row := rows[0]
	return model.ReviewSummary{
		Average: row.Average, Count: row.Count, WithPhotos: row.WithPhotos,
		Stars: map[string]int64{"1": row.Star1, "2": row.Star2, "3": row.Star3, "4": row.Star4, "5": row.Star5},
	}, nil
}

// reviewPhotos stores an empty list rather than null.
func reviewPhotos(photos []model.ReviewPhoto) []model.ReviewPhoto {
	if photos == nil {
		return []model.ReviewPhoto{}
	}
	return photos
}

func (r *EngagementRepository) ListWishlisterIDs(
	ctx context.Context,
	productID, afterID model.ID,
	limit int,
) ([]model.ID, error) {
	if limit < 1 || limit > 1000 {
		limit = 500
	}
	filter := bson.M{"product_id": productID}
	if !afterID.IsZero() {
		filter["user_id"] = bson.M{"$gt": afterID}
	}
	cursor, err := r.wishlists.Find(ctx, filter, options.Find().
		SetSort(bson.D{{Key: "user_id", Value: 1}}).
		SetLimit(int64(limit)).
		SetProjection(bson.M{"user_id": 1}))
	if err != nil {
		return nil, err
	}
	var entries []model.WishlistEntry
	if err := cursor.All(ctx, &entries); err != nil {
		return nil, err
	}
	ids := make([]model.ID, 0, len(entries))
	for _, entry := range entries {
		ids = append(ids, entry.UserID)
	}
	return ids, nil
}
