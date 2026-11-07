package repository

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.InventoryMovementRepository = (*InventoryMovementRepository)(nil)

type InventoryMovementRepository struct {
	collection *mongo.Collection
}

func NewInventoryMovementRepository(db *mongo.Database) *InventoryMovementRepository {
	return &InventoryMovementRepository{collection: db.Collection("inventory_movements")}
}

func (r *InventoryMovementRepository) AppendMany(
	ctx context.Context,
	movements []model.InventoryMovement,
) error {
	if len(movements) == 0 {
		return nil
	}
	now := time.Now().UTC()
	writes := make([]mongo.WriteModel, 0, len(movements))
	for index := range movements {
		if movements[index].ID.IsZero() {
			movements[index].ID = model.NewID()
		}
		if movements[index].CreatedAt.IsZero() {
			movements[index].CreatedAt = now
		}
		movement := movements[index]
		writes = append(writes, mongo.NewUpdateOneModel().
			SetFilter(bson.M{
				"reservation_id": movement.ReservationID,
				"type":           movement.Type,
			}).
			SetUpdate(bson.M{"$setOnInsert": movement}).
			SetUpsert(true))
	}
	_, err := r.collection.BulkWrite(ctx, writes)
	return err
}

func (r *InventoryMovementRepository) PageBySeller(
	ctx context.Context,
	sellerID model.ID,
	page, limit int,
) (*model.InventoryMovementPage, error) {
	page, limit = boundedPage(page, limit, 50)
	filter := bson.M{"seller_id": sellerID}
	total, err := r.collection.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	cursor, err := r.collection.Find(
		ctx,
		filter,
		options.Find().
			SetSort(bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}).
			SetSkip(int64((page-1)*limit)).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var items []model.InventoryMovement
	if err := cursor.All(ctx, &items); err != nil {
		return nil, err
	}
	if items == nil {
		items = []model.InventoryMovement{}
	}
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return &model.InventoryMovementPage{
		Items: items,
		Meta: model.PageMeta{
			Page: page, Limit: limit, Total: total, TotalPages: totalPages,
			HasNext: page < totalPages, HasPrevious: page > 1,
		},
	}, nil
}
