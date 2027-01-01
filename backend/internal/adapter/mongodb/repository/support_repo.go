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

var _ domain.SupportRepository = (*SupportRepository)(nil)
var _ domain.RefundRepository = (*RefundRepository)(nil)

type SupportRepository struct {
	collection *mongo.Collection
}

func NewSupportRepository(db *mongo.Database) *SupportRepository {
	return &SupportRepository{collection: db.Collection("support_tickets")}
}

func (r *SupportRepository) Create(ctx context.Context, ticket *model.SupportTicket) error {
	now := time.Now().UTC()
	if ticket.ID.IsZero() {
		ticket.ID = model.NewID()
	}
	ticket.CreatedAt = now
	ticket.UpdatedAt = now
	_, err := r.collection.InsertOne(ctx, ticket)
	return err
}

func (r *SupportRepository) FindByCustomer(
	ctx context.Context,
	customerID model.ID,
) ([]model.SupportTicket, error) {
	cursor, err := r.collection.Find(
		ctx,
		bson.M{"customer_id": customerID},
		options.Find().SetSort(bson.D{
			{Key: "updated_at", Value: -1},
			{Key: "_id", Value: -1},
		}),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var tickets []model.SupportTicket
	if err := cursor.All(ctx, &tickets); err != nil {
		return nil, err
	}
	if tickets == nil {
		tickets = []model.SupportTicket{}
	}
	return tickets, nil
}

func (r *SupportRepository) FindByID(
	ctx context.Context,
	id model.ID,
) (*model.SupportTicket, error) {
	var ticket model.SupportTicket
	err := r.collection.FindOne(ctx, bson.M{"_id": id}).Decode(&ticket)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &ticket, err
}

func (r *SupportRepository) FindAll(
	ctx context.Context,
	status string,
	page, limit int,
) ([]model.SupportTicket, model.PageMeta, error) {
	if page < 1 {
		page = 1
	}
	if limit < 1 || limit > 100 {
		limit = 20
	}
	filter := bson.M{}
	if status != "" {
		filter["status"] = status
	}
	total, err := r.collection.CountDocuments(ctx, filter)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	cursor, err := r.collection.Find(
		ctx,
		filter,
		options.Find().
			SetSort(bson.D{
				{Key: "updated_at", Value: -1},
				{Key: "_id", Value: -1},
			}).
			SetSkip(int64((page-1)*limit)).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	defer cursor.Close(ctx)
	var tickets []model.SupportTicket
	if err := cursor.All(ctx, &tickets); err != nil {
		return nil, model.PageMeta{}, err
	}
	if tickets == nil {
		tickets = []model.SupportTicket{}
	}
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return tickets, model.PageMeta{
		Page: page, Limit: limit, Total: total, TotalPages: totalPages,
		HasNext: page < totalPages, HasPrevious: page > 1,
	}, nil
}

func (r *SupportRepository) AddMessage(
	ctx context.Context,
	ticketID model.ID,
	message model.SupportMessage,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": ticketID, "status": bson.M{"$ne": model.TicketStatusClosed}},
		bson.M{
			"$push": bson.M{"messages": message},
			"$set":  bson.M{"updated_at": time.Now().UTC()},
		},
	)
	return result.MatchedCount == 1, err
}

func (r *SupportRepository) UpdateStatus(
	ctx context.Context,
	ticketID model.ID,
	status, priority string,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": ticketID},
		bson.M{"$set": bson.M{
			"status": status, "priority": priority, "updated_at": time.Now().UTC(),
		}},
	)
	return result.MatchedCount == 1, err
}

type RefundRepository struct {
	collection *mongo.Collection
}

func NewRefundRepository(db *mongo.Database) *RefundRepository {
	return &RefundRepository{collection: db.Collection("refund_requests")}
}

func (r *RefundRepository) Create(ctx context.Context, request *model.RefundRequest) error {
	now := time.Now().UTC()
	if request.ID.IsZero() {
		request.ID = model.NewID()
	}
	request.CreatedAt = now
	request.UpdatedAt = now
	_, err := r.collection.InsertOne(ctx, request)
	if mongo.IsDuplicateKeyError(err) {
		return domain.ErrRefundExists
	}
	return err
}

func (r *RefundRepository) FindByID(
	ctx context.Context,
	id model.ID,
) (*model.RefundRequest, error) {
	var request model.RefundRequest
	err := r.collection.FindOne(ctx, bson.M{"_id": id}).Decode(&request)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &request, err
}

func (r *RefundRepository) FindByOrder(
	ctx context.Context,
	orderID model.ID,
) (*model.RefundRequest, error) {
	var request model.RefundRequest
	err := r.collection.FindOne(ctx, bson.M{"order_id": orderID}).Decode(&request)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &request, err
}

func (r *RefundRepository) FindByCustomer(
	ctx context.Context,
	customerID model.ID,
) ([]model.RefundRequest, error) {
	cursor, err := r.collection.Find(
		ctx,
		bson.M{"customer_id": customerID},
		options.Find().SetSort(bson.D{
			{Key: "created_at", Value: -1},
			{Key: "_id", Value: -1},
		}),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var requests []model.RefundRequest
	if err := cursor.All(ctx, &requests); err != nil {
		return nil, err
	}
	if requests == nil {
		requests = []model.RefundRequest{}
	}
	return requests, nil
}

func (r *RefundRepository) FindAll(
	ctx context.Context,
	status string,
	page, limit int,
) ([]model.RefundRequest, model.PageMeta, error) {
	if page < 1 {
		page = 1
	}
	if limit < 1 || limit > 100 {
		limit = 20
	}
	filter := bson.M{}
	if status != "" {
		filter["status"] = status
	}
	total, err := r.collection.CountDocuments(ctx, filter)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	cursor, err := r.collection.Find(
		ctx,
		filter,
		options.Find().
			SetSort(bson.D{
				{Key: "created_at", Value: -1},
				{Key: "_id", Value: -1},
			}).
			SetSkip(int64((page-1)*limit)).
			SetLimit(int64(limit)),
	)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	defer cursor.Close(ctx)
	var requests []model.RefundRequest
	if err := cursor.All(ctx, &requests); err != nil {
		return nil, model.PageMeta{}, err
	}
	if requests == nil {
		requests = []model.RefundRequest{}
	}
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return requests, model.PageMeta{
		Page: page, Limit: limit, Total: total, TotalPages: totalPages,
		HasNext: page < totalPages, HasPrevious: page > 1,
	}, nil
}

func (r *RefundRepository) CountByCustomer(
	ctx context.Context,
	customerID model.ID,
	since time.Time,
) (int64, error) {
	return r.collection.CountDocuments(ctx, bson.M{
		"customer_id": customerID, "created_at": bson.M{"$gte": since}, "by_shop": bson.M{"$ne": true},
	})
}

func (r *RefundRepository) TransitionStatus(
	ctx context.Context,
	id model.ID,
	fromStatuses []string,
	status, resolution string,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": id, "status": bson.M{"$in": fromStatuses}},
		bson.M{"$set": bson.M{
			"status": status, "resolution": resolution, "updated_at": time.Now().UTC(),
		}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *RefundRepository) SetProviderState(
	ctx context.Context,
	id model.ID,
	provider, providerRefundID, providerStatus, failureReason string,
	requestedAt time.Time,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{
			"_id":    id,
			"status": model.RefundStatusApprovedPendingProvider,
			"$or": bson.A{
				bson.M{"provider_refund_id": bson.M{"$exists": false}},
				bson.M{"provider_refund_id": ""},
				bson.M{"provider_refund_id": providerRefundID},
			},
		},
		bson.M{"$set": bson.M{
			"payment_provider":        provider,
			"provider_refund_id":      providerRefundID,
			"provider_status":         providerStatus,
			"provider_failure_reason": failureReason,
			"provider_requested_at":   requestedAt,
			"next_reconcile_at":       requestedAt,
			"updated_at":              time.Now().UTC(),
		}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *RefundRepository) TransitionProviderStatus(
	ctx context.Context,
	id model.ID,
	fromStatuses []string,
	status, providerStatus, failureReason string,
	completedAt *time.Time,
) (bool, error) {
	set := bson.M{
		"status":                  status,
		"provider_status":         providerStatus,
		"provider_failure_reason": failureReason,
		"updated_at":              time.Now().UTC(),
	}
	if completedAt != nil {
		set["completed_at"] = completedAt.UTC()
	}
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": id, "status": bson.M{"$in": fromStatuses}},
		bson.M{
			"$set": set,
			"$unset": bson.M{
				"next_reconcile_at":     "",
				"reconcile_lease_until": "",
				"reconcile_worker_id":   "",
				"last_reconcile_error":  "",
			},
		},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *RefundRepository) ClaimProviderReconciliation(
	ctx context.Context,
	workerID string,
	now time.Time,
	lease time.Duration,
) (*model.RefundRequest, error) {
	return r.claim(ctx, bson.M{
		"status":             model.RefundStatusApprovedPendingProvider,
		"provider_refund_id": bson.M{"$type": "string", "$ne": ""},
	}, workerID, now, lease)
}

func (r *RefundRepository) ClaimSubmission(
	ctx context.Context,
	workerID string,
	now, createdAfter time.Time,
	lease time.Duration,
) (*model.RefundRequest, error) {
	return r.claim(ctx, bson.M{
		"by_shop":            true,
		"status":             model.RefundStatusApprovedPendingProvider,
		"provider_refund_id": bson.M{"$exists": false},
		"created_at":         bson.M{"$gt": createdAfter},
	}, workerID, now, lease)
}

// claim leases the matching refund that has waited longest.
func (r *RefundRepository) claim(
	ctx context.Context, filter bson.M, workerID string, now time.Time, lease time.Duration,
) (*model.RefundRequest, error) {
	filter["$and"] = bson.A{
		bson.M{"$or": bson.A{
			bson.M{"next_reconcile_at": bson.M{"$exists": false}},
			bson.M{"next_reconcile_at": bson.M{"$lte": now}},
		}},
		bson.M{"$or": bson.A{
			bson.M{"reconcile_lease_until": bson.M{"$exists": false}},
			bson.M{"reconcile_lease_until": bson.M{"$lte": now}},
		}},
	}
	update := bson.M{
		"$set": bson.M{
			"reconcile_worker_id":   workerID,
			"reconcile_lease_until": now.Add(lease),
			"updated_at":            now,
		},
		"$inc": bson.M{"reconcile_attempts": 1},
	}
	var request model.RefundRequest
	err := r.collection.FindOneAndUpdate(
		ctx,
		filter,
		update,
		options.FindOneAndUpdate().
			SetSort(bson.D{{Key: "next_reconcile_at", Value: 1}, {Key: "_id", Value: 1}}).
			SetReturnDocument(options.After),
	).Decode(&request)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &request, nil
}

func (r *RefundRepository) ScheduleProviderReconciliation(
	ctx context.Context,
	id model.ID,
	workerID string,
	retryAt time.Time,
	reason string,
) error {
	if len(reason) > 1_000 {
		reason = reason[:1_000]
	}
	_, err := r.collection.UpdateOne(
		ctx,
		bson.M{
			"_id":                 id,
			"status":              model.RefundStatusApprovedPendingProvider,
			"reconcile_worker_id": workerID,
		},
		bson.M{
			"$set": bson.M{
				"next_reconcile_at":    retryAt,
				"last_reconcile_error": reason,
				"updated_at":           time.Now().UTC(),
			},
			"$unset": bson.M{
				"reconcile_lease_until": "",
				"reconcile_worker_id":   "",
			},
		},
	)
	return err
}

func (r *RefundRepository) RequestProviderReconciliation(
	ctx context.Context,
	id model.ID,
	now time.Time,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{
			"_id":                id,
			"status":             model.RefundStatusApprovedPendingProvider,
			"provider_refund_id": bson.M{"$type": "string", "$ne": ""},
			"$or": bson.A{
				bson.M{"reconcile_lease_until": bson.M{"$exists": false}},
				bson.M{"reconcile_lease_until": bson.M{"$lte": now}},
			},
		},
		bson.M{
			"$set": bson.M{"next_reconcile_at": now, "updated_at": now},
			"$unset": bson.M{
				"reconcile_lease_until": "",
				"reconcile_worker_id":   "",
				"last_reconcile_error":  "",
			},
		},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

// PageByCustomer returns one page of a customer's tickets, recently updated
// first.
func (r *SupportRepository) PageByCustomer(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) ([]model.SupportTicket, model.PageMeta, error) {
	return findPage[model.SupportTicket](ctx, r.collection, bson.M{"customer_id": customerID},
		bson.D{{Key: "updated_at", Value: -1}, {Key: "_id", Value: -1}}, page)
}

// PageByCustomer returns one page of a customer's refund requests, newest
// first.
func (r *RefundRepository) PageByCustomer(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) ([]model.RefundRequest, model.PageMeta, error) {
	return findPage[model.RefundRequest](ctx, r.collection, bson.M{"customer_id": customerID},
		bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}, page)
}
