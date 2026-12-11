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
