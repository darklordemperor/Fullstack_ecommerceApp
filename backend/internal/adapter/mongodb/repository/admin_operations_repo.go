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

var _ domain.AdminOperationsRepository = (*AdminOperationsRepository)(nil)

type AdminOperationsRepository struct {
	orders      *mongo.Collection
	products    *mongo.Collection
	coupons     *mongo.Collection
	redemptions *mongo.Collection
	users       *mongo.Collection
	outbox      *mongo.Collection
	support     *mongo.Collection
	refunds     *mongo.Collection
	audit       *mongo.Collection
}

func NewAdminOperationsRepository(db *mongo.Database) *AdminOperationsRepository {
	return &AdminOperationsRepository{
		orders:      db.Collection("orders"),
		products:    db.Collection("products"),
		coupons:     db.Collection("coupons"),
		redemptions: db.Collection("coupon_redemptions"),
		users:       db.Collection("users"),
		outbox:      db.Collection("notification_outbox"),
		support:     db.Collection("support_tickets"),
		refunds:     db.Collection("refund_requests"),
		audit:       db.Collection("admin_audit_logs"),
	}
}

func (r *AdminOperationsRepository) PlatformStats(
	ctx context.Context,
) (*model.AdminPlatformStats, error) {
	stats := &model.AdminPlatformStats{}
	var err error
	stats.TotalUsers, err = r.users.CountDocuments(ctx, bson.M{})
	if err != nil {
		return nil, err
	}
	stats.TotalProducts, err = r.products.CountDocuments(ctx, bson.M{})
	if err != nil {
		return nil, err
	}

	cursor, err := r.orders.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$group", Value: bson.M{
			"_id":          nil,
			"total_orders": bson.M{"$sum": 1},
			"paid_gmv_satang": bson.M{"$sum": bson.M{"$cond": bson.A{
				bson.M{"$eq": bson.A{"$payment_status", model.PaymentStatusPaid}},
				bson.M{"$ifNull": bson.A{"$total_satang", 0}},
				0,
			}}},
		}}},
	})
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var rows []struct {
		TotalOrders   int64 `bson:"total_orders"`
		PaidGMVSatang int64 `bson:"paid_gmv_satang"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	if len(rows) > 0 {
		stats.TotalOrders = rows[0].TotalOrders
		stats.PaidGMVSatang = rows[0].PaidGMVSatang
	}
	return stats, nil
}

func (r *AdminOperationsRepository) Summary(
	ctx context.Context,
) (*model.AdminOperationsSummary, error) {
	summary := &model.AdminOperationsSummary{
		Orders: model.AdminOrderSummary{
			Statuses:        map[string]int64{},
			PaymentStatuses: map[string]int64{},
		},
		Queues: model.AdminQueueSummary{
			NotificationOutbox: map[string]int64{},
		},
		GeneratedAt: time.Now().UTC(),
	}
	if err := r.loadOrderSummary(ctx, &summary.Orders); err != nil {
		return nil, err
	}
	if err := r.loadCouponSummary(ctx, &summary.Coupons); err != nil {
		return nil, err
	}
	if err := r.loadQueueSummary(ctx, &summary.Queues); err != nil {
		return nil, err
	}
	var err error
	summary.ReviewQueue.OpenSupportTickets, err = r.support.CountDocuments(
		ctx,
		bson.M{"status": bson.M{"$in": bson.A{"open", "in_progress"}}},
	)
	if err != nil {
		return nil, err
	}
	summary.ReviewQueue.UrgentTickets, err = r.support.CountDocuments(
		ctx,
		bson.M{
			"status":   bson.M{"$in": bson.A{"open", "in_progress"}},
			"priority": "urgent",
		},
	)
	if err != nil {
		return nil, err
	}
	summary.ReviewQueue.PendingRefunds, err = r.refunds.CountDocuments(
		ctx,
		bson.M{"status": bson.M{"$in": bson.A{"pending", "manual_review"}}},
	)
	if err != nil {
		return nil, err
	}
	return summary, nil
}

func (r *AdminOperationsRepository) loadOrderSummary(
	ctx context.Context,
	target *model.AdminOrderSummary,
) error {
	type countBucket struct {
		ID    string `bson:"_id"`
		Count int64  `bson:"count"`
	}
	type overview struct {
		Total            int64 `bson:"total"`
		PaidGMVSatang    int64 `bson:"paid_gmv_satang"`
		DiscountSatang   int64 `bson:"discount_satang"`
		AwaitingPayment  int64 `bson:"awaiting_payment"`
		AwaitingShipment int64 `bson:"awaiting_shipment"`
	}
	var rows []struct {
		Overview []overview    `bson:"overview"`
		Statuses []countBucket `bson:"statuses"`
		Payments []countBucket `bson:"payments"`
	}
	cursor, err := r.orders.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$facet", Value: bson.M{
			"overview": bson.A{
				bson.M{"$group": bson.M{
					"_id":   nil,
					"total": bson.M{"$sum": 1},
					"paid_gmv_satang": bson.M{"$sum": bson.M{"$cond": bson.A{
						bson.M{"$eq": bson.A{"$payment_status", model.PaymentStatusPaid}},
						bson.M{"$ifNull": bson.A{"$total_satang", 0}},
						0,
					}}},
					"discount_satang": bson.M{"$sum": bson.M{"$cond": bson.A{
						bson.M{"$eq": bson.A{"$payment_status", model.PaymentStatusPaid}},
						bson.M{"$ifNull": bson.A{"$discount_satang", 0}},
						0,
					}}},
					"awaiting_payment": bson.M{"$sum": bson.M{"$cond": bson.A{
						bson.M{"$eq": bson.A{"$payment_status", model.PaymentStatusPending}},
						1,
						0,
					}}},
					"awaiting_shipment": bson.M{"$sum": bson.M{"$cond": bson.A{
						bson.M{"$and": bson.A{
							bson.M{"$eq": bson.A{"$payment_status", model.PaymentStatusPaid}},
							bson.M{"$in": bson.A{"$status", bson.A{
								model.OrderStatusPaid,
								model.OrderStatusProcessing,
							}}},
						}},
						1,
						0,
					}}},
				}},
			},
			"statuses": bson.A{
				bson.M{"$group": bson.M{"_id": "$status", "count": bson.M{"$sum": 1}}},
			},
			"payments": bson.A{
				bson.M{"$group": bson.M{"_id": "$payment_status", "count": bson.M{"$sum": 1}}},
			},
		}}},
	})
	if err != nil {
		return err
	}
	if err := cursor.All(ctx, &rows); err != nil {
		cursor.Close(ctx)
		return err
	}
	if err := cursor.Close(ctx); err != nil {
		return err
	}
	if len(rows) == 0 {
		return nil
	}
	if len(rows[0].Overview) > 0 {
		value := rows[0].Overview[0]
		target.Total = value.Total
		target.PaidGMVSatang = value.PaidGMVSatang
		target.DiscountSatang = value.DiscountSatang
		target.AwaitingPayment = value.AwaitingPayment
		target.AwaitingShipment = value.AwaitingShipment
	}
	for _, bucket := range rows[0].Statuses {
		target.Statuses[bucket.ID] = bucket.Count
	}
	for _, bucket := range rows[0].Payments {
		target.PaymentStatuses[bucket.ID] = bucket.Count
	}
	return nil
}

func (r *AdminOperationsRepository) loadCouponSummary(
	ctx context.Context,
	target *model.AdminCouponSummary,
) error {
	var rows []model.AdminCouponSummary
	cursor, err := r.coupons.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$group", Value: bson.M{
			"_id":   nil,
			"total": bson.M{"$sum": 1},
			"active": bson.M{"$sum": bson.M{"$cond": bson.A{
				bson.M{"$eq": bson.A{"$active", true}}, 1, 0,
			}}},
			"platform": bson.M{"$sum": bson.M{"$cond": bson.A{
				bson.M{"$eq": bson.A{"$owner_type", model.CouponOwnerPlatform}}, 1, 0,
			}}},
			"seller": bson.M{"$sum": bson.M{"$cond": bson.A{
				bson.M{"$eq": bson.A{"$owner_type", model.CouponOwnerSeller}}, 1, 0,
			}}},
			"redeemed_uses":          bson.M{"$sum": bson.M{"$ifNull": bson.A{"$used_count", 0}}},
			"reserved_uses":          bson.M{"$sum": bson.M{"$ifNull": bson.A{"$reserved_count", 0}}},
			"budget_satang":          bson.M{"$sum": bson.M{"$ifNull": bson.A{"$budget_satang", 0}}},
			"redeemed_budget_satang": bson.M{"$sum": bson.M{"$ifNull": bson.A{"$redeemed_budget_satang", 0}}},
			"reserved_budget_satang": bson.M{"$sum": bson.M{"$ifNull": bson.A{"$reserved_budget_satang", 0}}},
		}}},
		bson.D{{Key: "$project", Value: bson.M{"_id": 0}}},
	})
	if err != nil {
		return err
	}
	if err := cursor.All(ctx, &rows); err != nil {
		cursor.Close(ctx)
		return err
	}
	if err := cursor.Close(ctx); err != nil {
		return err
	}
	if len(rows) > 0 {
		*target = rows[0]
	}
	return nil
}

func (r *AdminOperationsRepository) loadQueueSummary(
	ctx context.Context,
	target *model.AdminQueueSummary,
) error {
	type countBucket struct {
		ID    string `bson:"_id"`
		Count int64  `bson:"count"`
	}
	type pending struct {
		CreatedAt time.Time `bson:"created_at"`
	}
	type failure struct {
		LastError string `bson:"last_error"`
	}
	var rows []struct {
		Statuses []countBucket `bson:"statuses"`
		Pending  []pending     `bson:"pending"`
		Failure  []failure     `bson:"failure"`
	}
	cursor, err := r.outbox.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$facet", Value: bson.M{
			"statuses": bson.A{
				bson.M{"$group": bson.M{"_id": "$status", "count": bson.M{"$sum": 1}}},
			},
			"pending": bson.A{
				bson.M{"$match": bson.M{"status": bson.M{"$in": bson.A{
					model.NotificationOutboxPending,
					model.NotificationOutboxProcessing,
				}}}},
				bson.M{"$sort": bson.M{"created_at": 1}},
				bson.M{"$limit": 1},
				bson.M{"$project": bson.M{"_id": 0, "created_at": 1}},
			},
			"failure": bson.A{
				bson.M{"$match": bson.M{"status": model.NotificationOutboxFailed}},
				bson.M{"$sort": bson.M{"updated_at": -1}},
				bson.M{"$limit": 1},
				bson.M{"$project": bson.M{"_id": 0, "last_error": 1}},
			},
		}}},
	})
	if err != nil {
		return err
	}
	if err := cursor.All(ctx, &rows); err != nil {
		cursor.Close(ctx)
		return err
	}
	if err := cursor.Close(ctx); err != nil {
		return err
	}
	if len(rows) == 0 {
		return nil
	}
	for _, bucket := range rows[0].Statuses {
		target.NotificationOutbox[bucket.ID] = bucket.Count
	}
	if len(rows[0].Pending) > 0 {
		value := rows[0].Pending[0].CreatedAt
		target.OldestPendingAt = &value
	}
	if len(rows[0].Failure) > 0 {
		target.LastFailure = rows[0].Failure[0].LastError
	}
	return nil
}

func (r *AdminOperationsRepository) OrderPage(
	ctx context.Context,
	query model.AdminOrderQuery,
) (*model.AdminOrderPage, error) {
	page, limit := boundedPage(query.Page, query.Limit, 50)
	filter := bson.M{}
	if query.Status != "" {
		filter["status"] = query.Status
	}
	if query.PaymentStatus != "" {
		filter["payment_status"] = query.PaymentStatus
	}
	total, err := r.orders.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	cursor, err := r.orders.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: filter}},
		bson.D{{Key: "$sort", Value: bson.D{
			{Key: "created_at", Value: -1},
			{Key: "_id", Value: -1},
		}}},
		bson.D{{Key: "$skip", Value: int64((page - 1) * limit)}},
		bson.D{{Key: "$limit", Value: int64(limit)}},
		bson.D{{Key: "$set", Value: bson.M{
			"item_count": bson.M{"$sum": bson.M{"$map": bson.M{
				"input": bson.M{"$ifNull": bson.A{"$items", bson.A{}}},
				"as":    "item",
				"in":    bson.M{"$ifNull": bson.A{"$$item.quantity", 0}},
			}}},
		}}},
		bson.D{{Key: "$project", Value: bson.M{
			"idempotency_key": 0,
			"items":           0,
		}}},
	})
	if err != nil {
		return nil, err
	}
	var items []model.AdminOrderRow
	if err := cursor.All(ctx, &items); err != nil {
		cursor.Close(ctx)
		return nil, err
	}
	if err := cursor.Close(ctx); err != nil {
		return nil, err
	}
	if items == nil {
		items = []model.AdminOrderRow{}
	}
	return &model.AdminOrderPage{
		Items: items,
		Meta:  adminPageMeta(page, limit, total),
	}, nil
}

func (r *AdminOperationsRepository) CouponRedemptions(
	ctx context.Context,
	couponID model.ID,
	status string,
	page, limit int,
) ([]model.AdminCouponRedemption, model.PageMeta, error) {
	page, limit = boundedPage(page, limit, 50)
	filter := bson.M{"coupon_id": couponID}
	if status != "" {
		filter["status"] = status
	}
	total, err := r.redemptions.CountDocuments(ctx, filter)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	cursor, err := r.redemptions.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: filter}},
		bson.D{{Key: "$sort", Value: bson.D{
			{Key: "created_at", Value: -1},
			{Key: "_id", Value: -1},
		}}},
		bson.D{{Key: "$skip", Value: int64((page - 1) * limit)}},
		bson.D{{Key: "$limit", Value: int64(limit)}},
		bson.D{{Key: "$lookup", Value: bson.M{
			"from":         r.users.Name(),
			"localField":   "user_id",
			"foreignField": "_id",
			"as":           "user",
		}}},
		bson.D{{Key: "$set", Value: bson.M{
			"user_name": bson.M{"$concat": bson.A{
				bson.M{"$ifNull": bson.A{
					bson.M{"$arrayElemAt": bson.A{"$user.name", 0}},
					"",
				}},
				" ",
				bson.M{"$ifNull": bson.A{
					bson.M{"$arrayElemAt": bson.A{"$user.lastname", 0}},
					"",
				}},
			}},
			"user_email": bson.M{"$ifNull": bson.A{
				bson.M{"$arrayElemAt": bson.A{"$user.email", 0}},
				"",
			}},
		}}},
		bson.D{{Key: "$project", Value: bson.M{
			"coupon_id":  0,
			"user":       0,
			"updated_at": 0,
		}}},
	})
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	var items []model.AdminCouponRedemption
	if err := cursor.All(ctx, &items); err != nil {
		cursor.Close(ctx)
		return nil, model.PageMeta{}, err
	}
	if err := cursor.Close(ctx); err != nil {
		return nil, model.PageMeta{}, err
	}
	if items == nil {
		items = []model.AdminCouponRedemption{}
	}
	return items, adminPageMeta(page, limit, total), nil
}

func (r *AdminOperationsRepository) FindCoupon(
	ctx context.Context,
	couponID model.ID,
) (*model.Coupon, error) {
	var coupon model.Coupon
	err := r.coupons.FindOne(ctx, bson.M{"_id": couponID}).Decode(&coupon)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &coupon, err
}

func (r *AdminOperationsRepository) RecordAudit(
	ctx context.Context,
	entry *model.AdminAuditLog,
) error {
	if entry.ID.IsZero() {
		entry.ID = model.NewID()
	}
	entry.CreatedAt = time.Now().UTC()
	_, err := r.audit.InsertOne(ctx, entry)
	return err
}

func (r *AdminOperationsRepository) AuditPage(
	ctx context.Context,
	query model.AdminAuditQuery,
) (*model.AdminAuditPage, error) {
	page, limit := boundedPage(query.Page, query.Limit, 50)
	filter := bson.M{}
	if query.Reference != "" {
		filter["$or"] = bson.A{
			bson.M{"request_id": query.Reference},
			bson.M{"trace_id": query.Reference},
		}
	}
	total, err := r.audit.CountDocuments(ctx, filter)
	if err != nil {
		return nil, err
	}
	cursor, err := r.audit.Find(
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
	var items []model.AdminAuditLog
	if err := cursor.All(ctx, &items); err != nil {
		cursor.Close(ctx)
		return nil, err
	}
	if err := cursor.Close(ctx); err != nil {
		return nil, err
	}
	if items == nil {
		items = []model.AdminAuditLog{}
	}
	return &model.AdminAuditPage{
		Items: items,
		Meta:  adminPageMeta(page, limit, total),
	}, nil
}

func boundedPage(page, limit, maxLimit int) (int, int) {
	if page < 1 {
		page = 1
	}
	if limit < 1 || limit > maxLimit {
		limit = 20
	}
	return page, limit
}

func adminPageMeta(page, limit int, total int64) model.PageMeta {
	totalPages := 0
	if total > 0 {
		totalPages = int((total + int64(limit) - 1) / int64(limit))
	}
	return model.PageMeta{
		Page: page, Limit: limit, Total: total, TotalPages: totalPages,
		HasNext: page < totalPages, HasPrevious: page > 1,
	}
}
