package repository

import (
	"context"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

var _ domain.SalesReportRepository = (*SalesReportRepository)(nil)

// SalesReportRepository aggregates orders, completed refunds and the payout
// ledger for the admin sales dashboard. Days are Bangkok calendar days.
type SalesReportRepository struct {
	orders  *mongo.Collection
	refunds *mongo.Collection
	ledger  *mongo.Collection
}

func NewSalesReportRepository(db *mongo.Database) *SalesReportRepository {
	return &SalesReportRepository{
		orders:  db.Collection("orders"),
		refunds: db.Collection("refund_requests"),
		ledger:  db.Collection("seller_ledger"),
	}
}

func inWindow(window model.SalesWindow) bson.M {
	return bson.M{"$gte": window.From, "$lt": window.To}
}

// timedMatch matches documents that meet common and whose time field is in
// the window, or, for documents written before that field existed, whose
// fallback field is. common is repeated inside each $or branch rather than
// left beside the $or: only then does the planner plan each branch on its
// own and bound both by one {common..., field, fallback} index. Left outside,
// it picked an index on the common fields alone and read every paid order
// (200,000 in the load test, about 0.7 s per report query, against 0.14 s).
func timedMatch(common bson.M, field, fallback string, window model.SalesWindow) bson.M {
	branch := func(extra bson.M) bson.M {
		merged := bson.M{}
		for key, value := range common {
			merged[key] = value
		}
		for key, value := range extra {
			merged[key] = value
		}
		return merged
	}
	return bson.M{"$or": bson.A{
		branch(bson.M{field: inWindow(window)}),
		branch(bson.M{field: nil, fallback: inWindow(window)}),
	}}
}

// bangkokDay renders a date expression as its Bangkok YYYY-MM-DD day.
func bangkokDay(date any) bson.M {
	return bson.M{"$dateToString": bson.M{
		"format": "%Y-%m-%d", "date": date, "timezone": model.SalesReportUTCOffset,
	}}
}

// paidOrders matches orders whose payment succeeded in the window: still
// paid, or paid and later refunded (the refund is reported on its own day).
// Orders paid before paid_at was recorded fall back to created_at.
func paidOrders(window model.SalesWindow) bson.D {
	return bson.D{{Key: "$match", Value: timedMatch(bson.M{
		"payment_status": bson.M{"$in": bson.A{model.PaymentStatusPaid, model.PaymentStatusRefunded}},
	}, "paid_at", "created_at", window)}}
}

func aggregateAll[T any](ctx context.Context, collection *mongo.Collection, pipeline mongo.Pipeline) ([]T, error) {
	cursor, err := collection.Aggregate(ctx, pipeline)
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
	rows := []T{}
	if err := cursor.All(ctx, &rows); err != nil {
		return nil, err
	}
	return rows, nil
}

func (r *SalesReportRepository) OrderSalesByDay(
	ctx context.Context,
	window model.SalesWindow,
) ([]model.SalesOrderDay, error) {
	rows, err := aggregateAll[struct {
		Date      string `bson:"_id"`
		GMVSatang int64  `bson:"gmv_satang"`
		Orders    int64  `bson:"orders"`
		Units     int64  `bson:"units"`
	}](ctx, r.orders, mongo.Pipeline{
		paidOrders(window),
		bson.D{{Key: "$group", Value: bson.M{
			"_id":        bangkokDay(bson.M{"$ifNull": bson.A{"$paid_at", "$created_at"}}),
			"gmv_satang": bson.M{"$sum": "$total_satang"},
			"orders":     bson.M{"$sum": 1},
			"units":      bson.M{"$sum": bson.M{"$sum": "$items.quantity"}},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "_id", Value: 1}}}},
	})
	if err != nil {
		return nil, err
	}
	days := make([]model.SalesOrderDay, len(rows))
	for i, row := range rows {
		days[i] = model.SalesOrderDay{Date: row.Date, GMVSatang: row.GMVSatang, Orders: row.Orders, Units: row.Units}
	}
	return days, nil
}

func (r *SalesReportRepository) TopSellers(
	ctx context.Context,
	window model.SalesWindow,
	limit int,
) ([]model.SalesTopSeller, error) {
	rows, err := aggregateAll[struct {
		SellerID   model.ID `bson:"_id"`
		SellerName string   `bson:"seller_name"`
		GMVSatang  int64    `bson:"gmv_satang"`
		Orders     int64    `bson:"orders"`
		Units      int64    `bson:"units"`
	}](ctx, r.orders, mongo.Pipeline{
		paidOrders(window),
		bson.D{{Key: "$group", Value: bson.M{
			"_id":         "$seller_id",
			"seller_name": bson.M{"$first": "$seller_name"},
			"gmv_satang":  bson.M{"$sum": "$total_satang"},
			"orders":      bson.M{"$sum": 1},
			"units":       bson.M{"$sum": bson.M{"$sum": "$items.quantity"}},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "gmv_satang", Value: -1}, {Key: "_id", Value: 1}}}},
		bson.D{{Key: "$limit", Value: limit}},
	})
	if err != nil {
		return nil, err
	}
	sellers := make([]model.SalesTopSeller, len(rows))
	for i, row := range rows {
		sellers[i] = model.SalesTopSeller{
			SellerID: row.SellerID, SellerName: row.SellerName,
			GMVSatang: row.GMVSatang, Orders: row.Orders, Units: row.Units,
		}
	}
	return sellers, nil
}

func (r *SalesReportRepository) TopProducts(
	ctx context.Context,
	window model.SalesWindow,
	limit int,
) ([]model.SalesTopProduct, error) {
	rows, err := aggregateAll[struct {
		ProductID   model.ID `bson:"_id"`
		Name        string   `bson:"name"`
		SellerName  string   `bson:"seller_name"`
		SalesSatang int64    `bson:"sales_satang"`
		Units       int64    `bson:"units"`
		Orders      int64    `bson:"orders"`
	}](ctx, r.orders, mongo.Pipeline{
		paidOrders(window),
		bson.D{{Key: "$unwind", Value: "$items"}},
		// One row per order and product first, so an order with two
		// variants of a product counts once.
		bson.D{{Key: "$group", Value: bson.M{
			"_id":         bson.M{"order": "$_id", "product": "$items.product_id"},
			"name":        bson.M{"$first": "$items.name"},
			"seller_name": bson.M{"$first": "$seller_name"},
			"units":       bson.M{"$sum": "$items.quantity"},
			"sales_satang": bson.M{"$sum": bson.M{"$multiply": bson.A{
				"$items.price_satang", "$items.quantity",
			}}},
		}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":          "$_id.product",
			"name":         bson.M{"$first": "$name"},
			"seller_name":  bson.M{"$first": "$seller_name"},
			"units":        bson.M{"$sum": "$units"},
			"sales_satang": bson.M{"$sum": "$sales_satang"},
			"orders":       bson.M{"$sum": 1},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "sales_satang", Value: -1}, {Key: "_id", Value: 1}}}},
		bson.D{{Key: "$limit", Value: limit}},
	})
	if err != nil {
		return nil, err
	}
	products := make([]model.SalesTopProduct, len(rows))
	for i, row := range rows {
		products[i] = model.SalesTopProduct{
			ProductID: row.ProductID, Name: row.Name, SellerName: row.SellerName,
			SalesSatang: row.SalesSatang, Units: row.Units, Orders: row.Orders,
		}
	}
	return products, nil
}

func (r *SalesReportRepository) CancelledOrdersByDay(
	ctx context.Context,
	window model.SalesWindow,
) ([]model.SalesCountDay, error) {
	rows, err := aggregateAll[struct {
		Date  string `bson:"_id"`
		Count int64  `bson:"count"`
	}](ctx, r.orders, mongo.Pipeline{
		bson.D{{Key: "$match", Value: timedMatch(
			bson.M{"status": model.OrderStatusCancelled}, "cancelled_at", "updated_at", window,
		)}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":   bangkokDay(bson.M{"$ifNull": bson.A{"$cancelled_at", "$updated_at"}}),
			"count": bson.M{"$sum": 1},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "_id", Value: 1}}}},
	})
	if err != nil {
		return nil, err
	}
	days := make([]model.SalesCountDay, len(rows))
	for i, row := range rows {
		days[i] = model.SalesCountDay{Date: row.Date, Count: row.Count}
	}
	return days, nil
}

func (r *SalesReportRepository) CompletedRefundsByDay(
	ctx context.Context,
	window model.SalesWindow,
) ([]model.SalesRefundDay, error) {
	rows, err := aggregateAll[struct {
		Date         string `bson:"_id"`
		AmountSatang int64  `bson:"amount_satang"`
		Count        int64  `bson:"count"`
	}](ctx, r.refunds, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{
			"status":       model.RefundStatusCompleted,
			"completed_at": inWindow(window),
		}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":           bangkokDay("$completed_at"),
			"amount_satang": bson.M{"$sum": "$amount_satang"},
			"count":         bson.M{"$sum": 1},
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "_id", Value: 1}}}},
	})
	if err != nil {
		return nil, err
	}
	days := make([]model.SalesRefundDay, len(rows))
	for i, row := range rows {
		days[i] = model.SalesRefundDay{Date: row.Date, AmountSatang: row.AmountSatang, Count: row.Count}
	}
	return days, nil
}

func (r *SalesReportRepository) CommissionByDay(
	ctx context.Context,
	window model.SalesWindow,
) ([]model.SalesCommissionDay, error) {
	commissionOf := func(kind string) bson.M {
		return bson.M{"$sum": bson.M{"$cond": bson.A{
			bson.M{"$eq": bson.A{"$kind", kind}}, "$commission_satang", 0,
		}}}
	}
	rows, err := aggregateAll[struct {
		Date            string `bson:"_id"`
		SalesSatang     int64  `bson:"sales_satang"`
		ReversalsSatang int64  `bson:"reversals_satang"`
	}](ctx, r.ledger, mongo.Pipeline{
		bson.D{{Key: "$match", Value: bson.M{
			"kind":       bson.M{"$in": bson.A{model.LedgerKindSale, model.LedgerKindRefundReversal}},
			"created_at": inWindow(window),
		}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":              bangkokDay("$created_at"),
			"sales_satang":     commissionOf(model.LedgerKindSale),
			"reversals_satang": commissionOf(model.LedgerKindRefundReversal),
		}}},
		bson.D{{Key: "$sort", Value: bson.D{{Key: "_id", Value: 1}}}},
	})
	if err != nil {
		return nil, err
	}
	days := make([]model.SalesCommissionDay, len(rows))
	for i, row := range rows {
		days[i] = model.SalesCommissionDay{Date: row.Date, SalesSatang: row.SalesSatang, ReversalsSatang: row.ReversalsSatang}
	}
	return days, nil
}

func (r *SalesReportRepository) ShopReturns(
	ctx context.Context,
	window model.SalesWindow,
) ([]model.SalesShopReturns, error) {
	rows, err := aggregateAll[struct {
		SellerID   model.ID `bson:"_id"`
		SellerName string   `bson:"seller_name"`
		Units      int64    `bson:"units"`
		Returned   int64    `bson:"returned"`
	}](ctx, r.orders, mongo.Pipeline{
		paidOrders(window),
		// One return per order at most; declined and cancelled ones never
		// came back.
		bson.D{{Key: "$lookup", Value: bson.M{
			"from": "return_requests", "localField": "_id", "foreignField": "order_id", "as": "returns",
			"pipeline": bson.A{
				bson.M{"$match": bson.M{"status": bson.M{"$nin": bson.A{model.ReturnStatusRejected, model.ReturnStatusCancelled}}}},
				bson.M{"$project": bson.M{"items.quantity": 1}},
			},
		}}},
		bson.D{{Key: "$group", Value: bson.M{
			"_id":         "$seller_id",
			"seller_name": bson.M{"$first": "$seller_name"},
			"units":       bson.M{"$sum": bson.M{"$sum": "$items.quantity"}},
			"returned": bson.M{"$sum": bson.M{"$sum": bson.M{"$map": bson.M{
				"input": "$returns", "in": bson.M{"$sum": "$$this.items.quantity"},
			}}}},
		}}},
		bson.D{{Key: "$match", Value: bson.M{"returned": bson.M{"$gt": 0}}}},
	})
	if err != nil {
		return nil, err
	}
	shops := make([]model.SalesShopReturns, len(rows))
	for i, row := range rows {
		shops[i] = model.SalesShopReturns{
			SellerID: row.SellerID, SellerName: row.SellerName, UnitsSold: row.Units, UnitsReturned: row.Returned,
		}
	}
	return shops, nil
}
