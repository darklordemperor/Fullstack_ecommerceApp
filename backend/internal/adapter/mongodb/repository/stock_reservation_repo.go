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

var _ domain.StockReservationRepository = (*StockReservationRepository)(nil)
var _ domain.StockReservationReader = (*StockReservationRepository)(nil)
var _ domain.ReservationOperationsRepository = (*StockReservationRepository)(nil)

type StockReservationRepository struct {
	collection *mongo.Collection
}

func NewStockReservationRepository(db *mongo.Database) *StockReservationRepository {
	return &StockReservationRepository{collection: db.Collection("stock_reservations")}
}

func (r *StockReservationRepository) CreateMany(
	ctx context.Context,
	reservations []model.StockReservation,
) error {
	if len(reservations) == 0 {
		return nil
	}
	now := time.Now().UTC()
	documents := make([]any, len(reservations))
	for index := range reservations {
		if reservations[index].ID.IsZero() {
			reservations[index].ID = model.NewID()
		}
		reservations[index].Status = model.StockReservationReserved
		reservations[index].CreatedAt = now
		reservations[index].UpdatedAt = now
		documents[index] = reservations[index]
	}
	_, err := r.collection.InsertMany(ctx, documents)
	return err
}

func (r *StockReservationRepository) FindByCheckout(
	ctx context.Context,
	checkoutID model.ID,
) ([]model.StockReservation, error) {
	cursor, err := r.collection.Find(
		ctx,
		bson.M{"checkout_id": checkoutID},
		options.Find().SetSort(bson.D{{Key: "_id", Value: 1}}),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var reservations []model.StockReservation
	if err := cursor.All(ctx, &reservations); err != nil {
		return nil, err
	}
	if reservations == nil {
		reservations = []model.StockReservation{}
	}
	return reservations, nil
}

func (r *StockReservationRepository) TransitionCheckout(
	ctx context.Context,
	checkoutID model.ID,
	from, to, reason string,
	purgeAt time.Time,
) (int64, error) {
	set := bson.M{
		"status":     to,
		"reason":     reason,
		"updated_at": time.Now().UTC(),
		"purge_at":   purgeAt,
	}
	result, err := r.collection.UpdateMany(
		ctx,
		bson.M{"checkout_id": checkoutID, "status": from},
		bson.M{"$set": set},
	)
	if err != nil {
		return 0, err
	}
	return result.ModifiedCount, nil
}

func (r *StockReservationRepository) FindExpiredCheckoutIDs(
	ctx context.Context,
	now time.Time,
	limit int,
) ([]model.ID, error) {
	if limit < 1 || limit > 500 {
		limit = 100
	}
	cursor, err := r.collection.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{
			"status":     model.StockReservationReserved,
			"expires_at": bson.M{"$lte": now},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "expires_at", Value: 1}}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":        "$checkout_id",
			"expires_at": bson.M{"$min": "$expires_at"},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "expires_at", Value: 1}}}},
		bson.D{{Key: "$limit", Value: int64(limit)}},
	})
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var rows []struct {
		CheckoutID model.ID `bson:"_id"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	ids := make([]model.ID, 0, len(rows))
	for _, row := range rows {
		ids = append(ids, row.CheckoutID)
	}
	return ids, nil
}

func (r *StockReservationRepository) FindAdminIssues(
	ctx context.Context,
	now, stuckBefore time.Time,
	page, limit int,
) (*model.AdminStockReservationPage, error) {
	page, limit = boundedPage(page, limit, 50)
	filter := bson.M{
		"status":     model.StockReservationReserved,
		"expires_at": bson.M{"$lte": now},
	}
	total, err := r.collection.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	cursor, err := r.collection.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: filter}},
		bson.D{{Key: "$sort", Value: bson.D{
			{Key: "expires_at", Value: 1},
			{Key: "_id", Value: 1},
		}}},
		bson.D{{Key: "$skip", Value: int64((page - 1) * limit)}},
		bson.D{{Key: "$limit", Value: int64(limit)}},
		bson.D{{Key: "$lookup", Value: bson.M{
			"from":         "checkout_requests",
			"localField":   "checkout_id",
			"foreignField": "_id",
			"as":           "checkout",
		}}},
		bson.D{{Key: "$set", Value: bson.M{
			"payment_status": bson.M{"$ifNull": bson.A{
				bson.M{"$arrayElemAt": bson.A{"$checkout.payment_status", 0}},
				"unknown",
			}},
		}}},
	})
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	type issueDocument struct {
		ID            model.ID  `bson:"_id"`
		CheckoutID    model.ID  `bson:"checkout_id"`
		UserID        model.ID  `bson:"user_id"`
		SellerID      model.ID  `bson:"seller_id"`
		ProductID     model.ID  `bson:"product_id"`
		ProductName   string    `bson:"product_name"`
		VariantID     string    `bson:"variant_id"`
		Quantity      int       `bson:"quantity"`
		Status        string    `bson:"status"`
		PaymentStatus string    `bson:"payment_status"`
		ExpiresAt     time.Time `bson:"expires_at"`
		CreatedAt     time.Time `bson:"created_at"`
		UpdatedAt     time.Time `bson:"updated_at"`
	}
	var rows []issueDocument
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	items := make([]model.AdminStockReservationRow, 0, len(rows))
	for _, row := range rows {
		issue := "expired"
		if !row.ExpiresAt.After(stuckBefore) {
			issue = "stuck"
		}
		overdue := now.Sub(row.ExpiresAt)
		if overdue < 0 {
			overdue = 0
		}
		items = append(items, model.AdminStockReservationRow{
			ID: row.ID, CheckoutID: row.CheckoutID, UserID: row.UserID,
			SellerID: row.SellerID, ProductID: row.ProductID,
			ProductName: row.ProductName, VariantID: row.VariantID,
			Quantity: row.Quantity, Status: row.Status,
			PaymentStatus: row.PaymentStatus, Issue: issue,
			OverdueSeconds: int64(overdue / time.Second),
			ExpiresAt:      row.ExpiresAt, CreatedAt: row.CreatedAt,
			UpdatedAt: row.UpdatedAt,
		})
	}
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return &model.AdminStockReservationPage{
		Items: items,
		Meta: model.PageMeta{
			Page: page, Limit: limit, Total: total, TotalPages: totalPages,
			HasNext: page < totalPages, HasPrevious: page > 1,
		},
	}, nil
}
