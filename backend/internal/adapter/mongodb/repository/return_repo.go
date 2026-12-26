package repository

import (
	"context"
	"errors"
	"strconv"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

var _ domain.ReturnRepository = (*ReturnRepository)(nil)

// openReturnStatuses are the statuses a shop still has to act on, or wait
// for the customer in.
var openReturnStatuses = bson.A{
	model.ReturnStatusRequested, model.ReturnStatusApproved,
	model.ReturnStatusShippedBack, model.ReturnStatusReceived,
}

type ReturnRepository struct {
	returns *mongo.Collection
}

func NewReturnRepository(db *mongo.Database) *ReturnRepository {
	return &ReturnRepository{returns: db.Collection("return_requests")}
}

func (r *ReturnRepository) Create(ctx context.Context, request *model.ReturnRequest) (bool, error) {
	request.ID = model.NewID()
	if _, err := r.returns.InsertOne(ctx, request); err != nil {
		if mongo.IsDuplicateKeyError(err) {
			return false, nil
		}
		return false, err
	}
	return true, nil
}

func (r *ReturnRepository) FindByID(ctx context.Context, id model.ID) (*model.ReturnRequest, error) {
	var request model.ReturnRequest
	err := r.returns.FindOne(ctx, bson.M{"_id": id}).Decode(&request)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &request, nil
}

func (r *ReturnRepository) Transition(
	ctx context.Context,
	id model.ID,
	from, to string,
	set map[string]any,
) (bool, error) {
	fields := bson.M{"status": to, "updated_at": time.Now().UTC()}
	for key, value := range set {
		fields[key] = value
	}
	result, err := r.returns.UpdateOne(ctx, bson.M{"_id": id, "status": from}, bson.M{"$set": fields})
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == 1, nil
}

func (r *ReturnRepository) AddPhoto(ctx context.Context, id model.ID, photo model.ReviewPhoto) (bool, error) {
	last := "photos." + strconv.Itoa(model.ReturnMaxPhotos-1)
	result, err := r.returns.UpdateOne(ctx,
		bson.M{"_id": id, "status": model.ReturnStatusRequested, last: bson.M{"$exists": false}},
		bson.M{"$push": bson.M{"photos": photo}, "$set": bson.M{"updated_at": time.Now().UTC()}},
	)
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == 1, nil
}

func (r *ReturnRepository) PageByCustomer(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) ([]model.ReturnRequest, model.PageMeta, error) {
	return findPage[model.ReturnRequest](ctx, r.returns, bson.M{"customer_id": customerID},
		bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}, page)
}

// PageBySeller lists a shop's returns, the open ones (oldest first, so the
// longest waiting comes first) or every one (newest first).
func (r *ReturnRepository) PageBySeller(
	ctx context.Context,
	sellerID model.ID,
	open bool,
	page model.PageRequest,
) ([]model.ReturnRequest, model.PageMeta, error) {
	filter := bson.M{"seller_id": sellerID}
	order := -1
	if open {
		filter["status"] = bson.M{"$in": openReturnStatuses}
		order = 1
	}
	return findPage[model.ReturnRequest](ctx, r.returns, filter,
		bson.D{{Key: "created_at", Value: order}, {Key: "_id", Value: order}}, page)
}

func (r *ReturnRepository) MarkRestocked(ctx context.Context, id model.ID, at time.Time) (bool, error) {
	result, err := r.returns.UpdateOne(ctx, bson.M{
		"_id":          id,
		"kind":         model.ReturnKindRefund,
		"status":       model.ReturnStatusRefundRequested,
		"restocked_at": bson.M{"$exists": false},
	}, bson.M{"$set": bson.M{"restocked_at": at, "updated_at": at}})
	if err != nil {
		return false, err
	}
	return result.ModifiedCount == 1, nil
}

func (r *ReturnRepository) PageForAdmin(
	ctx context.Context,
	filter string,
	page model.PageRequest,
) ([]model.ReturnRequest, model.PageMeta, error) {
	query := bson.M{}
	sort := bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}
	switch filter {
	case model.ReturnFilterOpen:
		// Waiting longest first: these are the returns that may be stuck.
		query["status"] = bson.M{"$in": openReturnStatuses}
		sort = bson.D{{Key: "updated_at", Value: 1}, {Key: "_id", Value: 1}}
	case model.ReturnFilterClosed:
		query["status"] = bson.M{"$nin": openReturnStatuses}
	}
	return findPage[model.ReturnRequest](ctx, r.returns, query, sort, page)
}

func (r *ReturnRepository) FindByCustomer(ctx context.Context, customerID model.ID) ([]model.ReturnRequest, error) {
	cursor, err := r.returns.Find(ctx, bson.M{"customer_id": customerID},
		options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}}))
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	requests := []model.ReturnRequest{}
	if err := cursor.All(ctx, &requests); err != nil {
		return nil, err
	}
	return requests, nil
}

func (r *ReturnRepository) ReturnedUnitsBySeller(
	ctx context.Context,
	sellerID model.ID,
	from, to time.Time,
) ([]model.ProductReturnUnits, error) {
	cursor, err := r.returns.Aggregate(ctx, mongo.Pipeline{
		// A return is never older than its order, so this narrows the scan.
		bson.D{{Key: "$match", Value: bson.M{
			"seller_id":  sellerID,
			"status":     bson.M{"$nin": bson.A{model.ReturnStatusRejected, model.ReturnStatusCancelled}},
			"created_at": bson.M{"$gte": from},
		}}},
		bson.D{{Key: "$lookup", Value: bson.M{
			"from": "orders", "localField": "order_id", "foreignField": "_id", "as": "order",
			"pipeline": bson.A{bson.M{"$project": bson.M{"created_at": 1}}},
		}}},
		bson.D{{Key: "$unwind", Value: "$order"}},
		bson.D{{Key: "$match", Value: bson.M{"order.created_at": bson.M{"$gte": from, "$lt": to}}}},
		bson.D{{Key: "$unwind", Value: "$items"}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":   bson.M{"product_id": "$items.product_id", "reason": "$reason"},
			"name":  bson.M{"$first": "$items.name"},
			"units": bson.M{"$sum": "$items.quantity"},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "_id.product_id", Value: 1}, {Key: "_id.reason", Value: 1}}}},
	})
	if err != nil {
		return nil, err
	}
	var rows []struct {
		Key struct {
			ProductID model.ID `bson:"product_id"`
			Reason    string   `bson:"reason"`
		} `bson:"_id"`
		Name  string `bson:"name"`
		Units int64  `bson:"units"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	units := make([]model.ProductReturnUnits, 0, len(rows))
	for _, row := range rows {
		units = append(units, model.ProductReturnUnits{
			ProductID: row.Key.ProductID, Name: row.Name, Reason: row.Key.Reason, Units: row.Units,
		})
	}
	return units, nil
}
