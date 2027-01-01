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

var _ domain.PointsRepository = (*PointsRepository)(nil)

// PointsRepository stores point_accounts, point_lots, point_spends and
// point_entries.
type PointsRepository struct {
	db *mongo.Database
}

func NewPointsRepository(db *mongo.Database) *PointsRepository {
	return &PointsRepository{db: db}
}

type pointLotDocument struct {
	ID        model.ID  `bson:"_id"`
	UserID    model.ID  `bson:"user_id"`
	OrderID   model.ID  `bson:"order_id"`
	Kind      string    `bson:"kind"`
	Points    int       `bson:"points"`
	Left      int       `bson:"left"`
	CreatedAt time.Time `bson:"created_at"`
	ExpiresAt time.Time `bson:"expires_at"`
	Reminded  bool      `bson:"reminded,omitempty"`
}

type pointEntryDocument struct {
	ID        model.ID  `bson:"_id"`
	UserID    model.ID  `bson:"user_id"`
	Kind      string    `bson:"kind"`
	Points    int       `bson:"points"`
	OrderID   model.ID  `bson:"order_id,omitempty"`
	CreatedAt time.Time `bson:"created_at"`
}

type pointSpendDocument struct {
	CheckoutID model.ID                 `bson:"_id"`
	UserID     model.ID                 `bson:"user_id"`
	Points     int                      `bson:"points"`
	Parts      []pointSpendPartDocument `bson:"parts"`
	Released   bool                     `bson:"released"`
	CreatedAt  time.Time                `bson:"created_at"`
}

type pointSpendPartDocument struct {
	LotID  model.ID `bson:"lot_id"`
	Points int      `bson:"points"`
}

type pointAccountDocument struct {
	Owed int `bson:"owed"`
}

func (r *PointsRepository) Lock(ctx context.Context, userID model.ID) (int, error) {
	var account pointAccountDocument
	err := r.db.Collection("point_accounts").FindOneAndUpdate(ctx, bson.M{"_id": userID},
		bson.M{"$inc": bson.M{"changes": 1}, "$setOnInsert": bson.M{"owed": 0}},
		options.FindOneAndUpdate().SetUpsert(true).SetReturnDocument(options.After),
	).Decode(&account)
	return account.Owed, err
}

func (r *PointsRepository) Owed(ctx context.Context, userID model.ID) (int, error) {
	account, err := findPointDocument[pointAccountDocument](ctx, r.db.Collection("point_accounts"), bson.M{"_id": userID})
	if err != nil || account == nil {
		return 0, err
	}
	return account.Owed, nil
}

func (r *PointsRepository) SetOwed(ctx context.Context, userID model.ID, points int) error {
	_, err := r.db.Collection("point_accounts").UpdateOne(ctx,
		bson.M{"_id": userID}, bson.M{"$set": bson.M{"owed": points}})
	return err
}

func (r *PointsRepository) OpenLots(ctx context.Context, userID model.ID, now time.Time) ([]model.PointLot, error) {
	return r.lots(ctx, bson.M{"user_id": userID, "left": bson.M{"$gt": 0}, "expires_at": bson.M{"$gt": now}})
}

// Lots lists everything the customer ever received, for the data export.
func (r *PointsRepository) Lots(ctx context.Context, userID model.ID) ([]model.PointLot, error) {
	return r.lots(ctx, bson.M{"user_id": userID})
}

func (r *PointsRepository) lots(ctx context.Context, filter bson.M) ([]model.PointLot, error) {
	cursor, err := r.db.Collection("point_lots").Find(ctx, filter,
		options.Find().SetSort(bson.D{{Key: "expires_at", Value: 1}, {Key: "_id", Value: 1}}))
	if err != nil {
		return nil, err
	}
	var documents []pointLotDocument
	if err := cursor.All(ctx, &documents); err != nil {
		return nil, err
	}
	lots := make([]model.PointLot, len(documents))
	for i, document := range documents {
		lots[i] = model.PointLot(document)
	}
	return lots, nil
}

func (r *PointsRepository) FindLots(ctx context.Context, ids []model.ID) ([]model.PointLot, error) {
	return r.lots(ctx, bson.M{"_id": bson.M{"$in": ids}})
}

func (r *PointsRepository) FindOrderLot(ctx context.Context, orderID model.ID, kind string) (*model.PointLot, error) {
	document, err := findPointDocument[pointLotDocument](ctx, r.db.Collection("point_lots"),
		bson.M{"order_id": orderID, "kind": kind})
	return (*model.PointLot)(document), err
}

func (r *PointsRepository) SaveLots(ctx context.Context, lots ...model.PointLot) error {
	if len(lots) == 0 {
		return nil
	}
	writes := make([]mongo.WriteModel, len(lots))
	for i, lot := range lots {
		writes[i] = mongo.NewReplaceOneModel().
			SetFilter(bson.M{"_id": lot.ID}).SetReplacement(pointLotDocument(lot)).SetUpsert(true)
	}
	_, err := r.db.Collection("point_lots").BulkWrite(ctx, writes)
	return err
}

func (r *PointsRepository) FindSpend(ctx context.Context, checkoutID model.ID) (*model.PointSpend, error) {
	document, err := findPointDocument[pointSpendDocument](ctx, r.db.Collection("point_spends"), bson.M{"_id": checkoutID})
	if err != nil || document == nil {
		return nil, err
	}
	spend := &model.PointSpend{
		CheckoutID: document.CheckoutID, UserID: document.UserID, Points: document.Points,
		Released: document.Released, CreatedAt: document.CreatedAt,
	}
	for _, part := range document.Parts {
		spend.Parts = append(spend.Parts, model.PointSpendPart(part))
	}
	return spend, nil
}

func (r *PointsRepository) SaveSpend(ctx context.Context, spend model.PointSpend) error {
	document := pointSpendDocument{
		CheckoutID: spend.CheckoutID, UserID: spend.UserID, Points: spend.Points,
		Parts: make([]pointSpendPartDocument, len(spend.Parts)), Released: spend.Released, CreatedAt: spend.CreatedAt,
	}
	for i, part := range spend.Parts {
		document.Parts[i] = pointSpendPartDocument(part)
	}
	_, err := r.db.Collection("point_spends").ReplaceOne(ctx,
		bson.M{"_id": spend.CheckoutID}, document, options.Replace().SetUpsert(true))
	return err
}

func (r *PointsRepository) AddEntry(ctx context.Context, entry model.PointEntry) error {
	_, err := r.db.Collection("point_entries").InsertOne(ctx, pointEntryDocument(entry))
	return err
}

func (r *PointsRepository) Entries(ctx context.Context, userID model.ID, limit int) ([]model.PointEntry, error) {
	cursor, err := r.db.Collection("point_entries").Find(ctx, bson.M{"user_id": userID},
		options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}).SetLimit(int64(limit)))
	if err != nil {
		return nil, err
	}
	var documents []pointEntryDocument
	if err := cursor.All(ctx, &documents); err != nil {
		return nil, err
	}
	entries := make([]model.PointEntry, len(documents))
	for i, document := range documents {
		entries[i] = model.PointEntry(document)
	}
	return entries, nil
}

func (r *PointsRepository) DueOrders(ctx context.Context, now time.Time, limit int) ([]model.ID, error) {
	cursor, err := r.db.Collection("orders").Find(ctx, bson.M{"points_due_at": bson.M{"$lte": now}},
		options.Find().SetSort(bson.D{{Key: "points_due_at", Value: 1}}).SetLimit(int64(limit)).
			SetProjection(bson.M{"_id": 1}))
	if err != nil {
		return nil, err
	}
	var documents []struct {
		ID model.ID `bson:"_id"`
	}
	if err := cursor.All(ctx, &documents); err != nil {
		return nil, err
	}
	ids := make([]model.ID, len(documents))
	for i, document := range documents {
		ids[i] = document.ID
	}
	return ids, nil
}

func (r *PointsRepository) SetOrderDue(ctx context.Context, orderID model.ID, at *time.Time) error {
	update := bson.M{"$unset": bson.M{"points_due_at": ""}}
	if at != nil {
		update = bson.M{"$set": bson.M{"points_due_at": *at}}
	}
	_, err := r.db.Collection("orders").UpdateOne(ctx, bson.M{"_id": orderID}, update)
	return err
}

func (r *PointsRepository) HasOpenClaim(ctx context.Context, orderID model.ID) (bool, error) {
	for collection, closed := range map[string]bson.A{
		// A return in refund_requested goes on as a refund request.
		"return_requests": {
			model.ReturnStatusRejected, model.ReturnStatusCancelled,
			model.ReturnStatusRefundRequested, model.ReturnStatusReplacementShipped,
		},
		"refund_requests": {model.RefundStatusRejected, model.RefundStatusCompleted},
	} {
		count, err := r.db.Collection(collection).CountDocuments(ctx,
			bson.M{"order_id": orderID, "status": bson.M{"$nin": closed}}, options.Count().SetLimit(1))
		if err != nil || count > 0 {
			return count > 0, err
		}
	}
	return false, nil
}

// findPointDocument returns nil when nothing matches.
func findPointDocument[T any](ctx context.Context, collection *mongo.Collection, filter bson.M) (*T, error) {
	var document T
	err := collection.FindOne(ctx, filter).Decode(&document)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &document, nil
}
