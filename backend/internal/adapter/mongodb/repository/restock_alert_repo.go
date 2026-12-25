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

var _ domain.RestockAlertRepository = (*RestockAlertRepository)(nil)

type RestockAlertRepository struct {
	alerts *mongo.Collection
}

func NewRestockAlertRepository(db *mongo.Database) *RestockAlertRepository {
	return &RestockAlertRepository{alerts: db.Collection("restock_alerts")}
}

func (r *RestockAlertRepository) Subscribe(ctx context.Context, alert *model.RestockAlert) error {
	_, err := r.alerts.UpdateOne(ctx,
		bson.M{"user_id": alert.UserID, "product_id": alert.ProductID},
		bson.M{
			"$set": bson.M{
				"seller_id":     alert.SellerID,
				"status":        model.RestockAlertWaiting,
				"subscribed_at": alert.SubscribedAt.UTC(),
			},
			"$unset":       bson.M{"notified_at": ""},
			"$setOnInsert": bson.M{"_id": model.NewID()},
		},
		options.UpdateOne().SetUpsert(true),
	)
	// Two concurrent first subscriptions: the other one created the alert.
	if mongo.IsDuplicateKeyError(err) {
		return nil
	}
	return err
}

func (r *RestockAlertRepository) Unsubscribe(ctx context.Context, userID, productID model.ID) error {
	_, err := r.alerts.DeleteOne(ctx, bson.M{"user_id": userID, "product_id": productID})
	return err
}

func (r *RestockAlertRepository) Find(
	ctx context.Context,
	userID, productID model.ID,
) (*model.RestockAlert, error) {
	var alert model.RestockAlert
	err := r.alerts.FindOne(ctx, bson.M{"user_id": userID, "product_id": productID}).Decode(&alert)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &alert, nil
}

func (r *RestockAlertRepository) Due(ctx context.Context, limit int) ([]model.RestockAlert, error) {
	cursor, err := r.alerts.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$match", Value: bson.M{"status": model.RestockAlertWaiting}}},
		{{Key: "$lookup", Value: bson.M{
			"from":         "products",
			"localField":   "product_id",
			"foreignField": "_id",
			"pipeline": bson.A{
				bson.M{"$match": bson.M{"stock": bson.M{"$gt": 0}, "hidden": notHidden}},
				bson.M{"$project": bson.M{"_id": 1}},
			},
			"as": "available",
		}}},
		{{Key: "$match", Value: bson.M{"available.0": bson.M{"$exists": true}}}},
		{{Key: "$sort", Value: bson.D{{Key: "subscribed_at", Value: 1}, {Key: "_id", Value: 1}}}},
		{{Key: "$limit", Value: limit}},
		{{Key: "$project", Value: bson.M{"available": 0}}},
	})
	if err != nil {
		return nil, err
	}
	var due []model.RestockAlert
	if err := cursor.All(ctx, &due); err != nil {
		return nil, err
	}
	return due, nil
}

func (r *RestockAlertRepository) MarkNotified(
	ctx context.Context,
	id model.ID,
	subscribedAt, at time.Time,
) error {
	_, err := r.alerts.UpdateOne(ctx,
		bson.M{"_id": id, "status": model.RestockAlertWaiting, "subscribed_at": subscribedAt.UTC()},
		bson.M{"$set": bson.M{"status": model.RestockAlertNotified, "notified_at": at.UTC()}},
	)
	return err
}

func (r *RestockAlertRepository) DemandBySeller(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.RestockDemand, model.PageMeta, error) {
	cursor, err := r.alerts.Aggregate(ctx, mongo.Pipeline{
		{{Key: "$match", Value: bson.M{"seller_id": sellerID, "status": model.RestockAlertWaiting}}},
		{{Key: "$group", Value: bson.M{"_id": "$product_id", "waiting": bson.M{"$sum": 1}}}},
		{{Key: "$facet", Value: bson.M{
			"total": bson.A{bson.M{"$count": "count"}},
			"items": bson.A{
				bson.M{"$sort": bson.D{{Key: "waiting", Value: -1}, {Key: "_id", Value: 1}}},
				bson.M{"$skip": page.Skip()},
				bson.M{"$limit": page.Limit},
				bson.M{"$lookup": bson.M{
					"from": "products", "localField": "_id", "foreignField": "_id",
					"pipeline": bson.A{bson.M{"$project": bson.M{"name": 1}}},
					"as":       "product",
				}},
				bson.M{"$project": bson.M{
					"_id": 0, "product_id": "$_id", "waiting": 1,
					"product_name": bson.M{"$ifNull": bson.A{bson.M{"$first": "$product.name"}, ""}},
				}},
			},
		}}},
	})
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	var result []struct {
		Total []struct {
			Count int64 `bson:"count"`
		} `bson:"total"`
		Items []struct {
			ProductID   model.ID `bson:"product_id"`
			ProductName string   `bson:"product_name"`
			Waiting     int64    `bson:"waiting"`
		} `bson:"items"`
	}
	if err := cursor.All(ctx, &result); err != nil {
		return nil, model.PageMeta{}, err
	}
	demand := []model.RestockDemand{}
	var total int64
	if len(result) > 0 {
		if len(result[0].Total) > 0 {
			total = result[0].Total[0].Count
		}
		for _, item := range result[0].Items {
			demand = append(demand, model.RestockDemand(item))
		}
	}
	return demand, model.NewPageMeta(page, total), nil
}
