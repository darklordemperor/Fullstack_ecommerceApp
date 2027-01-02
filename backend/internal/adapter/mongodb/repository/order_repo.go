package repository

import (
	"context"
	"errors"
	"regexp"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
	"go.mongodb.org/mongo-driver/v2/mongo/options"
)

// Compile-time proof the MongoDB implementation satisfies the domain port.
var _ domain.OrderRepository = (*OrderRepository)(nil)

// newestFirst sorts orders by creation time descending, matching the
// {seller_id/customer_id, created_at:-1} indexes so the sort is index-backed.
var newestFirst = options.Find().SetSort(bson.D{{Key: "created_at", Value: -1}})

type OrderRepository struct {
	collection *mongo.Collection
}

func NewOrderRepository(db *mongo.Database) *OrderRepository {
	return &OrderRepository{collection: db.Collection("orders")}
}

func (r *OrderRepository) CreateMany(ctx context.Context, orders []model.Order) error {
	if len(orders) == 0 {
		return nil
	}
	docs := make([]interface{}, len(orders))
	now := time.Now().UTC()
	for i := range orders {
		if orders[i].ID.IsZero() {
			orders[i].ID = model.NewID()
		}
		if orders[i].Status == "" {
			orders[i].Status = model.OrderStatusPendingPayment
		}
		if orders[i].PaymentStatus == "" {
			orders[i].PaymentStatus = model.PaymentStatusPending
		}
		orders[i].CreatedAt = now
		orders[i].UpdatedAt = now
		docs[i] = orders[i]
	}
	_, err := r.collection.InsertMany(ctx, docs)
	return err
}

func (r *OrderRepository) FindBySeller(ctx context.Context, sellerID model.ID) ([]model.Order, error) {
	cursor, err := r.collection.Find(ctx, bson.M{"seller_id": sellerID}, newestFirst)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var orders []model.Order
	if err := cursor.All(ctx, &orders); err != nil {
		return nil, err
	}
	return orders, nil
}

// FindForShipping lists the shop's orders with these ids; without ids, the
// paid ones that wait for their parcel, oldest first.
func (r *OrderRepository) FindForShipping(
	ctx context.Context, sellerID model.ID, ids []model.ID, limit int,
) ([]model.Order, error) {
	filter := bson.M{"seller_id": sellerID}
	if ids != nil {
		filter["_id"] = bson.M{"$in": ids}
	} else {
		filter["payment_status"] = model.PaymentStatusPaid
		filter["status"] = bson.M{"$in": bson.A{model.OrderStatusPaid, model.OrderStatusProcessing}}
	}
	cursor, err := r.collection.Find(ctx, filter,
		options.Find().SetSort(bson.D{{Key: "created_at", Value: 1}, {Key: "_id", Value: 1}}).SetLimit(int64(limit)))
	if err != nil {
		return nil, err
	}
	var orders []model.Order
	if err := cursor.All(ctx, &orders); err != nil {
		return nil, err
	}
	return orders, nil
}

// FindBySellerBetween lists at most limit orders placed in [from, to), oldest
// first.
func (r *OrderRepository) FindBySellerBetween(
	ctx context.Context, sellerID model.ID, from, to time.Time, limit int,
) ([]model.Order, error) {
	cursor, err := r.collection.Find(ctx,
		bson.M{"seller_id": sellerID, "created_at": bson.M{"$gte": from, "$lt": to}},
		options.Find().SetSort(bson.D{{Key: "created_at", Value: 1}, {Key: "_id", Value: 1}}).SetLimit(int64(limit)))
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var orders []model.Order
	if err := cursor.All(ctx, &orders); err != nil {
		return nil, err
	}
	return orders, nil
}

func (r *OrderRepository) FindByCustomer(ctx context.Context, customerID model.ID) ([]model.Order, error) {
	cursor, err := r.collection.Find(ctx, bson.M{"customer_id": customerID}, newestFirst)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var orders []model.Order
	if err := cursor.All(ctx, &orders); err != nil {
		return nil, err
	}
	return orders, nil
}

func (r *OrderRepository) FindByCustomerAndID(
	ctx context.Context,
	customerID, orderID model.ID,
) (*model.Order, error) {
	var order model.Order
	err := r.collection.FindOne(ctx, bson.M{"_id": orderID, "customer_id": customerID}).Decode(&order)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &order, err
}

func (r *OrderRepository) FindBySellerAndID(
	ctx context.Context,
	sellerID, orderID model.ID,
) (*model.Order, error) {
	var order model.Order
	err := r.collection.FindOne(ctx, bson.M{
		"_id": orderID, "seller_id": sellerID,
	}).Decode(&order)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	return &order, err
}

func (r *OrderRepository) FindAll(ctx context.Context) ([]model.Order, error) {
	cursor, err := r.collection.Find(ctx, bson.M{}, newestFirst)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var orders []model.Order
	if err := cursor.All(ctx, &orders); err != nil {
		return nil, err
	}
	return orders, nil
}

func (r *OrderRepository) UpdatePaymentByIDs(
	ctx context.Context,
	ids []model.ID,
	provider, reference, paymentStatus, orderStatus string,
) error {
	if len(ids) == 0 {
		return nil
	}
	now := time.Now().UTC()
	set := bson.M{
		"payment_provider": provider, "payment_reference": reference,
		"payment_status": paymentStatus, "status": orderStatus,
		"updated_at": now,
	}
	if orderStatus == model.OrderStatusPaid {
		set["paid_at"] = now
	}
	_, err := r.collection.UpdateMany(ctx, bson.M{"_id": bson.M{"$in": ids}}, bson.M{"$set": set})
	return err
}

func (r *OrderRepository) CancelByIDs(
	ctx context.Context,
	ids []model.ID,
	provider, reference, reason string,
) error {
	if len(ids) == 0 {
		return nil
	}
	now := time.Now().UTC()
	set := bson.M{
		"payment_provider": provider, "payment_reference": reference,
		"payment_status": model.PaymentStatusFailed, "status": model.OrderStatusCancelled,
		"cancelled_at": now, "updated_at": now,
	}
	if reason != "" {
		set["cancel_reason"] = reason
	}
	_, err := r.collection.UpdateMany(ctx, bson.M{"_id": bson.M{"$in": ids}}, bson.M{"$set": set})
	return err
}

// CancelPaid cancels a paid order of the shop that is not shipped yet. The
// payment stays paid until its refund completes (MarkRefunded).
func (r *OrderRepository) CancelPaid(ctx context.Context, sellerID, orderID model.ID, reason string) (bool, error) {
	now := time.Now().UTC()
	result, err := r.collection.UpdateOne(ctx, bson.M{
		"_id": orderID, "seller_id": sellerID, "payment_status": model.PaymentStatusPaid,
		"status": bson.M{"$in": bson.A{model.OrderStatusPaid, model.OrderStatusProcessing}},
	}, bson.M{
		"$set": bson.M{
			"status": model.OrderStatusCancelled, "cancel_reason": reason, "cancelled_at": now, "updated_at": now,
		},
		"$unset": bson.M{"ship_alert": ""},
	})
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

// SplitPaid stores both parts of a paid order that is not shipped, each keeping
// the order's times. False when the order moved on.
func (r *OrderRepository) SplitPaid(ctx context.Context, rest, split *model.Order) (bool, error) {
	result, err := r.collection.UpdateOne(ctx, bson.M{
		"_id": rest.ID, "seller_id": rest.SellerID, "payment_status": model.PaymentStatusPaid,
		"status": bson.M{"$in": bson.A{model.OrderStatusPaid, model.OrderStatusProcessing}},
	}, bson.M{"$set": bson.M{
		"items": rest.Items, "subtotal_satang": rest.SubtotalSatang, "discount_satang": rest.DiscountSatang,
		"seller_discount_satang": rest.SellerDiscountSatang, "platform_discount_satang": rest.PlatformDiscountSatang,
		"points_discount_satang": rest.PointsDiscountSatang, "coupon_applications": rest.CouponApplications,
		"total": rest.Total, "total_satang": rest.TotalSatang, "updated_at": time.Now().UTC(),
	}})
	if err != nil || result.MatchedCount == 0 {
		return false, err
	}
	_, err = r.collection.InsertOne(ctx, *split)
	return err == nil, err
}

// FindSplits lists the orders that were split from this one.
func (r *OrderRepository) FindSplits(ctx context.Context, customerID, orderID model.ID) ([]model.Order, error) {
	cursor, err := r.collection.Find(ctx, bson.M{"customer_id": customerID, "split_from": orderID})
	if err != nil {
		return nil, err
	}
	var orders []model.Order
	return orders, cursor.All(ctx, &orders)
}

// cancelReasonCounts groups the cancelled orders that match by their reason.
func cancelReasonCounts(
	ctx context.Context, orders *mongo.Collection, match bson.M,
) ([]model.CancelReasonOrders, error) {
	rows, err := aggregateAll[struct {
		Reason string `bson:"_id"`
		Orders int64  `bson:"orders"`
	}](ctx, orders, mongo.Pipeline{
		bson.D{{Key: "$match", Value: match}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":    bson.M{"$ifNull": bson.A{"$cancel_reason", model.CancelReasonNotGiven}},
			"orders": bson.M{"$sum": 1},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "orders", Value: -1}, {Key: "_id", Value: 1}}}},
	})
	if err != nil {
		return nil, err
	}
	reasons := make([]model.CancelReasonOrders, len(rows))
	for i, row := range rows {
		reasons[i] = model.CancelReasonOrders{Reason: row.Reason, Orders: row.Orders}
	}
	return reasons, nil
}

func (r *OrderRepository) MarkPartlyRefunded(
	ctx context.Context,
	orderID model.ID,
	paymentReference string,
	amountSatang, itemsSatang int64,
) (bool, error) {
	now := time.Now().UTC()
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{
			"_id":               orderID,
			"payment_reference": paymentReference,
			"payment_status":    model.PaymentStatusPaid,
			"refunded_satang":   bson.M{"$exists": false},
		},
		bson.M{"$set": bson.M{
			"refunded_satang":       amountSatang,
			"refunded_items_satang": itemsSatang,
			"refunded_at":           now,
			"points_due_at":         now,
			"updated_at":            now,
		}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *OrderRepository) MarkRefunded(
	ctx context.Context,
	orderID model.ID,
	paymentReference string,
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{
			"_id":               orderID,
			"payment_reference": paymentReference,
			"payment_status":    model.PaymentStatusPaid,
		},
		bson.M{"$set": bson.M{
			"payment_status": model.PaymentStatusRefunded,
			"status":         model.OrderStatusRefunded,
			"refunded_at":    time.Now().UTC(),
			"points_due_at":  time.Now().UTC(),
			"updated_at":     time.Now().UTC(),
		}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *OrderRepository) UpdateFulfillment(
	ctx context.Context,
	orderID, sellerID model.ID,
	fromStatus, toStatus, carrier, tracking string,
) (bool, error) {
	now := time.Now().UTC()
	set := bson.M{"status": toStatus, "updated_at": now}
	if toStatus == model.OrderStatusShipped {
		set["tracking_carrier"] = carrier
		set["tracking_number"] = tracking
		set["shipped_at"] = now
	}
	if toStatus == model.OrderStatusProcessing {
		set["processing_at"] = now
	}
	if toStatus == model.OrderStatusDelivered {
		set["delivered_at"] = now
		set["review_reminder"] = model.ReviewReminderWaiting
		// The worker works out when the points are given.
		set["points_due_at"] = now
	}
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": orderID, "seller_id": sellerID, "status": fromStatus},
		bson.M{"$set": set},
	)
	return result.MatchedCount == 1, err
}

func (r *OrderRepository) ChangeAddress(
	ctx context.Context,
	orderID, customerID model.ID,
	status string,
	address model.ShippingAddress,
) (bool, error) {
	if status != model.OrderStatusPendingPayment && status != model.OrderStatusPaid {
		return false, nil
	}
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": orderID, "customer_id": customerID, "status": status},
		bson.M{"$set": bson.M{
			"shipping_address": address, "delivery_address": address.Formatted(), "updated_at": time.Now().UTC(),
		}},
	)
	if err != nil {
		return false, err
	}
	return result.MatchedCount == 1, nil
}

func (r *OrderRepository) HasDeliveredProduct(
	ctx context.Context,
	customerID, productID model.ID,
) (bool, error) {
	count, err := r.collection.CountDocuments(ctx, bson.M{
		"customer_id": customerID,
		"status":      model.OrderStatusDelivered,
		"items":       bson.M{"$elemMatch": bson.M{"product_id": productID}},
	}, options.Count().SetLimit(1))
	return count > 0, err
}

func (r *OrderRepository) CountDeliveredByCustomer(
	ctx context.Context,
	customerID model.ID,
	since time.Time,
) (int64, error) {
	return r.collection.CountDocuments(ctx, bson.M{
		"customer_id":  customerID,
		"status":       model.OrderStatusDelivered,
		"delivered_at": bson.M{"$gte": since},
	})
}

func (r *OrderRepository) SellerAnalytics(
	ctx context.Context,
	sellerID model.ID,
	from, to time.Time,
) (*model.SellerAnalytics, error) {
	match := bson.M{
		"seller_id":      sellerID,
		"payment_status": model.PaymentStatusPaid,
		"created_at":     bson.M{"$gte": from, "$lt": to},
	}
	analytics := &model.SellerAnalytics{
		From: from, To: to,
		Daily: []model.SellerDailyMetric{}, TopProducts: []model.SellerProductMetric{},
	}

	overviewCursor, err := r.collection.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: match}},
		bson.D{{Key: "$addFields", Value: bson.M{
			"units": bson.M{"$sum": "$items.quantity"},
		}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":            nil,
			"paid_orders":    bson.M{"$sum": 1},
			"units_sold":     bson.M{"$sum": "$units"},
			"revenue_satang": bson.M{"$sum": "$total_satang"},
		}}},
	})
	if err != nil {
		return nil, err
	}
	var overview []struct {
		PaidOrders    int64 `bson:"paid_orders"`
		UnitsSold     int64 `bson:"units_sold"`
		RevenueSatang int64 `bson:"revenue_satang"`
	}
	if err := overviewCursor.All(ctx, &overview); err != nil {
		overviewCursor.Close(ctx)
		return nil, err
	}
	overviewCursor.Close(ctx)
	if len(overview) > 0 {
		analytics.PaidOrders = overview[0].PaidOrders
		analytics.UnitsSold = overview[0].UnitsSold
		analytics.RevenueSatang = overview[0].RevenueSatang
		if analytics.PaidOrders > 0 {
			analytics.AverageOrderSatang = analytics.RevenueSatang / analytics.PaidOrders
		}
	}

	dailyCursor, err := r.collection.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: match}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id": bson.M{"$dateToString": bson.M{
				"format": "%Y-%m-%d", "date": "$created_at", "timezone": "UTC",
			}},
			"orders":         bson.M{"$sum": 1},
			"revenue_satang": bson.M{"$sum": "$total_satang"},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "_id", Value: 1}}}},
		bson.D{{Key: "$project", Value: bson.M{
			"_id": 0, "date": "$_id", "orders": 1, "revenue_satang": 1,
		}}},
	})
	if err != nil {
		return nil, err
	}
	if err := dailyCursor.All(ctx, &analytics.Daily); err != nil {
		dailyCursor.Close(ctx)
		return nil, err
	}
	dailyCursor.Close(ctx)

	topCursor, err := r.collection.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: match}},
		bson.D{{Key: "$unwind", Value: "$items"}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":          "$items.product_id",
			"name":         bson.M{"$first": "$items.name"},
			"units_sold":   bson.M{"$sum": "$items.quantity"},
			"sales_satang": bson.M{"$sum": lineTotalSatang},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "sales_satang", Value: -1}}}},
		bson.D{{Key: "$limit", Value: 5}},
		bson.D{{Key: "$project", Value: bson.M{
			"_id": 0, "product_id": "$_id", "name": 1,
			"units_sold": 1, "sales_satang": 1,
		}}},
	})
	if err != nil {
		return nil, err
	}
	if err := topCursor.All(ctx, &analytics.TopProducts); err != nil {
		topCursor.Close(ctx)
		return nil, err
	}
	topCursor.Close(ctx)

	analytics.CancelReasons, err = cancelReasonCounts(ctx, r.collection, bson.M{
		"seller_id":      sellerID,
		"payment_status": model.PaymentStatusFailed,
		"status":         model.OrderStatusCancelled,
		"created_at":     bson.M{"$gte": from, "$lt": to},
	})
	if err != nil {
		return nil, err
	}
	return analytics, nil
}

func (r *OrderRepository) SellerPublicMetrics(
	ctx context.Context,
	sellerID model.ID,
) (*model.SellerPublicMetrics, error) {
	cursor, err := r.collection.Find(
		ctx,
		bson.M{
			"seller_id":      sellerID,
			"payment_status": model.PaymentStatusPaid,
			"status": bson.M{"$nin": bson.A{
				model.OrderStatusCancelled,
				model.OrderStatusRefunded,
			}},
		},
		options.Find().SetProjection(bson.M{
			"items.quantity": 1,
			"status":         1,
			"created_at":     1,
			"shipped_at":     1,
		}),
	)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	var orders []model.Order
	if err := cursor.All(ctx, &orders); err != nil {
		return nil, err
	}
	return sellerPublicMetricsFromOrders(orders), nil
}

func sellerPublicMetricsFromOrders(
	orders []model.Order,
) *model.SellerPublicMetrics {
	metrics := &model.SellerPublicMetrics{}
	var responded, shipped, onTime int64
	var shippingHours float64
	for _, order := range orders {
		for _, item := range order.Items {
			if item.Quantity > 0 {
				metrics.UnitsSold += int64(item.Quantity)
			}
		}
		switch order.Status {
		case model.OrderStatusProcessing, model.OrderStatusShipped, model.OrderStatusDelivered:
			responded++
		}
		if order.ShippedAt != nil {
			shipped++
			elapsed := order.ShippedAt.UTC().Sub(order.CreatedAt.UTC()).Hours()
			if elapsed < 0 {
				elapsed = 0
			}
			shippingHours += elapsed
			if elapsed <= 48 {
				onTime++
			}
		}
	}
	if len(orders) > 0 {
		metrics.ResponseRate = float64(responded) * 100 / float64(len(orders))
	}
	if shipped > 0 {
		metrics.OnTimeShippingRate = float64(onTime) * 100 / float64(shipped)
		metrics.AverageShipHours = shippingHours / float64(shipped)
	}
	return metrics
}

var newestOrdersFirst = bson.D{{Key: "created_at", Value: -1}, {Key: "_id", Value: -1}}

// PageBySeller returns one page of a seller's orders, newest first.
func (r *OrderRepository) PageBySeller(
	ctx context.Context,
	sellerID model.ID,
	query model.OrderListQuery,
) ([]model.Order, model.PageMeta, error) {
	filter := orderListFilter(bson.M{"seller_id": sellerID}, query, "customer_name")
	return findPage[model.Order](ctx, r.collection, filter, newestOrdersFirst, query.Page)
}

// PageByCustomer returns one page of a customer's orders, newest first.
func (r *OrderRepository) PageByCustomer(
	ctx context.Context,
	customerID model.ID,
	query model.OrderListQuery,
) ([]model.Order, model.PageMeta, error) {
	filter := orderListFilter(bson.M{"customer_id": customerID}, query, "seller_name")
	return findPage[model.Order](ctx, r.collection, filter, newestOrdersFirst, query.Page)
}

// orderListFilter narrows the orders of one customer or shop, which owned
// selects, by status and search. It reads only those orders, so the search
// needs no index of its own. otherSide is the field with the other party's name.
func orderListFilter(owned bson.M, query model.OrderListQuery, otherSide string) bson.M {
	if len(query.Statuses) > 0 {
		owned["status"] = bson.M{"$in": query.Statuses}
	}
	terms := model.SearchTerms(query.Search)
	if len(terms) == 0 {
		return owned
	}
	clauses := make(bson.A, 0, len(terms))
	for _, term := range terms {
		pattern := bson.Regex{Pattern: regexp.QuoteMeta(term), Options: "i"}
		fields := bson.A{
			bson.M{"items.name": pattern},
			bson.M{otherSide: pattern},
			bson.M{"tracking_number": pattern},
		}
		// The app shows "#" and the last characters of the order's id. A
		// shorter end would match orders by chance.
		if ending := strings.ToLower(strings.TrimPrefix(term, "#")); len(ending) >= 4 {
			fields = append(fields, bson.M{"$expr": bson.M{"$regexMatch": bson.M{
				"input": bson.M{"$toString": "$_id"}, "regex": regexp.QuoteMeta(ending) + "$",
			}}})
		}
		clauses = append(clauses, bson.M{"$or": fields})
	}
	owned["$and"] = clauses
	return owned
}

// Page returns one page of all orders matching search (order ID, customer,
// shop or status), newest first.
func (r *OrderRepository) Page(
	ctx context.Context,
	page model.PageRequest,
	search string,
) ([]model.Order, model.PageMeta, error) {
	filter := searchFilter(search, "customer_name", "seller_name", "status")
	return findPage[model.Order](ctx, r.collection, filter, newestOrdersFirst, page)
}

// FindByID reads one order regardless of its owner (payout bookkeeping).
func (r *OrderRepository) FindByID(ctx context.Context, orderID model.ID) (*model.Order, error) {
	var order model.Order
	err := r.collection.FindOne(ctx, bson.M{"_id": orderID}).Decode(&order)
	if errors.Is(err, mongo.ErrNoDocuments) {
		return nil, nil
	}
	if err != nil {
		return nil, err
	}
	return &order, nil
}

// FindSettledAfter pages delivered and refunded orders by id, for the
// payout ledger backfill.
func (r *OrderRepository) FindSettledAfter(ctx context.Context, afterID model.ID, limit int) ([]model.Order, error) {
	filter := bson.M{
		"status":       bson.M{"$in": bson.A{model.OrderStatusDelivered, model.OrderStatusRefunded}},
		"delivered_at": bson.M{"$exists": true},
	}
	if !afterID.IsZero() {
		filter["_id"] = bson.M{"$gt": afterID}
	}
	cursor, err := r.collection.Find(ctx, filter,
		options.Find().SetSort(bson.D{{Key: "_id", Value: 1}}).SetLimit(int64(limit)))
	if err != nil {
		return nil, err
	}
	orders := []model.Order{}
	if err := cursor.All(ctx, &orders); err != nil {
		return nil, err
	}
	return orders, nil
}

func (r *OrderRepository) SellerUnitsBought(
	ctx context.Context,
	sellerID model.ID,
	productIDs []model.ID,
	from, to time.Time,
) (map[model.ID]int64, error) {
	bought := make(map[model.ID]int64, len(productIDs))
	if len(productIDs) == 0 {
		return bought, nil
	}
	cursor, err := r.collection.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{
			"seller_id":        sellerID,
			"payment_status":   bson.M{"$in": bson.A{model.PaymentStatusPaid, model.PaymentStatusRefunded}},
			"created_at":       bson.M{"$gte": from, "$lt": to},
			"items.product_id": bson.M{"$in": productIDs},
		}}},
		bson.D{{Key: "$unwind", Value: "$items"}},
		bson.D{{Key: "$match", Value: bson.M{"items.product_id": bson.M{"$in": productIDs}}}},
		bson.D{{Key: "$group", Value: bson.M{"_id": "$items.product_id", "units": bson.M{"$sum": "$items.quantity"}}}},
	})
	if err != nil {
		return nil, err
	}
	var rows []struct {
		ProductID model.ID `bson:"_id"`
		Units     int64    `bson:"units"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	for _, row := range rows {
		bought[row.ProductID] = row.Units
	}
	return bought, nil
}

func (r *OrderRepository) SellerLinesSold(
	ctx context.Context,
	sellerID model.ID,
	from, to time.Time,
) ([]model.SoldLine, error) {
	cursor, err := r.collection.Aggregate(ctx, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{
			"seller_id":      sellerID,
			"payment_status": bson.M{"$in": bson.A{model.PaymentStatusPaid, model.PaymentStatusRefunded}},
			"created_at":     bson.M{"$gte": from, "$lt": to},
		}}},
		bson.D{{Key: "$unwind", Value: "$items"}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id": bson.M{
				"product": "$items.product_id",
				"variant": bson.M{"$ifNull": bson.A{"$items.variant_id", ""}},
			},
			"units": bson.M{"$sum": "$items.quantity"},
		}}},
	})
	if err != nil {
		return nil, err
	}
	var rows []struct {
		ID struct {
			Product model.ID `bson:"product"`
			Variant string   `bson:"variant"`
		} `bson:"_id"`
		Units int64 `bson:"units"`
	}
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	sold := make([]model.SoldLine, len(rows))
	for i, row := range rows {
		sold[i] = model.SoldLine{ProductID: row.ID.Product, VariantID: row.ID.Variant, Units: row.Units}
	}
	return sold, nil
}

// lineTotalSatang is model.CartItem.LineTotalSatang of an unwound order line.
var lineTotalSatang = bson.M{"$subtract": bson.A{
	bson.M{"$multiply": bson.A{"$items.price_satang", "$items.quantity"}},
	bson.M{"$ifNull": bson.A{"$items.bundle_discount_satang", 0}},
}}
