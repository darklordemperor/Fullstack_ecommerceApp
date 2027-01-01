//go:build integration

package app_test

import (
	"net/http"
	"slices"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestAdminSalesReportBangkokDays writes orders, refunds and ledger entries
// around Bangkok midnights and checks each lands on the right day.
func TestAdminSalesReportBangkokDays(t *testing.T) {
	server := newIntegrationServer(t)
	admin := login(t, server, testAdminEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	ctx := t.Context()

	sellerA, sellerB := bson.NewObjectID(), bson.NewObjectID()
	lamp, chair, pen := bson.NewObjectID(), bson.NewObjectID(), bson.NewObjectID()
	at := func(value string) time.Time {
		parsed, err := time.Parse(time.RFC3339, value)
		if err != nil {
			t.Fatal(err)
		}
		return parsed
	}
	item := func(product bson.ObjectID, name string, price, quantity int64) bson.M {
		return bson.M{"product_id": product, "name": name, "price_satang": price, "quantity": quantity}
	}
	order := func(seller bson.ObjectID, sellerName, status, payment string, total int64, items bson.A, times bson.M) bson.M {
		created := at("2026-11-30T00:00:00Z")
		doc := bson.M{
			"_id": bson.NewObjectID(), "customer_id": customer.User.ID, "seller_id": seller, "seller_name": sellerName,
			"items": items, "total_satang": total, "status": status, "payment_status": payment,
			"created_at": created, "updated_at": created,
		}
		for key, value := range times {
			doc[key] = value
		}
		return doc
	}
	orders := []any{
		// 23:59:59 on 1 Dec in Bangkok.
		order(sellerA, "Lamp Shop", model.OrderStatusPaid, model.PaymentStatusPaid, 100_000,
			bson.A{item(lamp, "Lamp", 50_000, 2)}, bson.M{"paid_at": at("2026-12-01T16:59:59Z")}),
		// 00:00 on 2 Dec in Bangkok; two variants of one product count as one order.
		order(sellerA, "Lamp Shop", model.OrderStatusDelivered, model.PaymentStatusPaid, 30_000,
			bson.A{item(lamp, "Lamp", 10_000, 1), item(lamp, "Lamp", 10_000, 2)}, bson.M{"paid_at": at("2026-12-01T17:00:00Z")}),
		// Refunded later: still a sale on the day it was paid.
		order(sellerB, "Chair Shop", model.OrderStatusRefunded, model.PaymentStatusRefunded, 200_000,
			bson.A{item(chair, "Chair", 200_000, 1)}, bson.M{"paid_at": at("2026-12-02T03:00:00Z")}),
		// Paid before paid_at was recorded: its creation day.
		order(sellerB, "Chair Shop", model.OrderStatusPaid, model.PaymentStatusPaid, 5_000,
			bson.A{item(pen, "Pen", 5_000, 1)}, bson.M{"created_at": at("2026-12-03T05:00:00Z")}),
		// Not paid: no sale.
		order(sellerA, "Lamp Shop", model.OrderStatusPendingPayment, model.PaymentStatusPending, 70_000,
			bson.A{item(lamp, "Lamp", 70_000, 1)}, bson.M{"created_at": at("2026-12-02T05:00:00Z")}),
		// Paid after the range (5 Dec in Bangkok).
		order(sellerA, "Lamp Shop", model.OrderStatusPaid, model.PaymentStatusPaid, 90_000,
			bson.A{item(lamp, "Lamp", 90_000, 1)}, bson.M{"paid_at": at("2026-12-04T17:00:00Z")}),
		// Cancelled (expired), and a legacy cancellation without cancelled_at.
		order(sellerA, "Lamp Shop", model.OrderStatusCancelled, model.PaymentStatusFailed, 10_000,
			bson.A{item(lamp, "Lamp", 10_000, 1)}, bson.M{
				"cancelled_at": at("2026-12-03T10:00:00Z"), "cancel_reason": model.CancelReasonExpired,
			}),
		order(sellerB, "Chair Shop", model.OrderStatusCancelled, model.PaymentStatusFailed, 10_000,
			bson.A{item(chair, "Chair", 10_000, 1)}, bson.M{"updated_at": at("2026-12-01T01:00:00Z")}),
	}
	if _, err := server.database.Collection("orders").InsertMany(ctx, orders); err != nil {
		t.Fatal(err)
	}
	refund := func(status string, amount int64, completed *time.Time) bson.M {
		doc := bson.M{
			"_id": bson.NewObjectID(), "order_id": bson.NewObjectID(), "customer_id": customer.User.ID,
			"reason": "integration sales report refund", "status": status, "amount_satang": amount,
			"currency": "THB", "created_at": at("2026-12-01T00:00:00Z"), "updated_at": at("2026-12-01T00:00:00Z"),
		}
		if completed != nil {
			doc["completed_at"] = *completed
		}
		return doc
	}
	inRange, nextDay := at("2026-12-03T16:00:00Z"), at("2026-12-03T17:30:00Z")
	if _, err := server.database.Collection("refund_requests").InsertMany(ctx, []any{
		refund(model.RefundStatusCompleted, 200_000, &inRange),
		refund(model.RefundStatusCompleted, 1_000, &nextDay),
		refund(model.RefundStatusPending, 3_000, nil),
	}); err != nil {
		t.Fatal(err)
	}
	ledger := func(kind string, commission int64, created string) bson.M {
		return bson.M{
			"_id": bson.NewObjectID(), "seller_id": sellerA, "kind": kind, "order_id": bson.NewObjectID(),
			"commission_satang": commission, "created_at": at(created), "available_at": at(created),
		}
	}
	if _, err := server.database.Collection("seller_ledger").InsertMany(ctx, []any{
		ledger(model.LedgerKindSale, 5_000, "2026-12-02T02:00:00Z"),
		ledger(model.LedgerKindRefundReversal, -5_000, "2026-12-03T02:00:00Z"),
		ledger(model.LedgerKindPayout, 0, "2026-12-03T03:00:00Z"),
		ledger(model.LedgerKindSale, 7_000, "2026-11-30T16:59:00Z"), // 30 Nov in Bangkok
	}); err != nil {
		t.Fatal(err)
	}

	entry := func(kind string, points int, created string) bson.M {
		return bson.M{"_id": bson.NewObjectID(), "user_id": customer.User.ID, "kind": kind, "points": points, "created_at": at(created)}
	}
	if _, err := server.database.Collection("point_entries").InsertMany(ctx, []any{
		entry(model.PointsEarned, 100, "2026-12-01T02:00:00Z"),
		entry(model.PointsEarned, 20, "2026-12-02T02:00:00Z"),
		entry(model.PointsSpent, -50, "2026-12-02T03:00:00Z"),
		entry(model.PointsReleased, 10, "2026-12-02T04:00:00Z"),
		entry(model.PointsReturned, 5, "2026-12-03T04:00:00Z"),
		entry(model.PointsTakenBack, -15, "2026-12-03T05:00:00Z"),
		entry(model.PointsEarned, 900, "2026-12-03T17:00:00Z"), // 4 Dec in Bangkok
	}); err != nil {
		t.Fatal(err)
	}
	lot := func(left int, expires time.Time) bson.M {
		return bson.M{
			"_id": bson.NewObjectID(), "user_id": customer.User.ID, "order_id": bson.NewObjectID(),
			"kind": model.PointsEarned, "points": 100, "left": left, "expires_at": expires,
		}
	}
	if _, err := server.database.Collection("point_lots").InsertMany(ctx, []any{
		lot(7, at("2026-12-02T00:00:00Z")),
		lot(0, at("2026-12-02T00:00:00Z")),
		lot(9, at("2026-11-02T00:00:00Z")), // expired before the range
		lot(40, time.Now().Add(time.Hour)),
		lot(3, time.Now().AddDate(1, 0, 0)),
	}); err != nil {
		t.Fatal(err)
	}
	if _, err := server.database.Collection("point_accounts").InsertOne(ctx, bson.M{"_id": bson.NewObjectID(), "owed": 4}); err != nil {
		t.Fatal(err)
	}

	response := server.request(t, http.MethodGet, "/api/v1/admin/sales?from=2026-12-01&to=2026-12-03", admin.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var report model.AdminSalesReport
	decodeJSON(t, response.Data, &report)

	want := []model.SalesDay{
		{Date: "2026-12-01", GMVSatang: 100_000, Orders: 1, Units: 2, CancelledOrders: 1},
		{Date: "2026-12-02", GMVSatang: 230_000, Orders: 2, Units: 4, CommissionSatang: 5_000},
		{Date: "2026-12-03", GMVSatang: 5_000, Orders: 1, Units: 1, CommissionSatang: -5_000,
			RefundsSatang: 200_000, RefundCount: 1, CancelledOrders: 1},
	}
	if len(report.Daily) != len(want) {
		t.Fatalf("daily = %+v", report.Daily)
	}
	for i, day := range want {
		if report.Daily[i] != day {
			t.Fatalf("day %d = %+v, want %+v", i, report.Daily[i], day)
		}
	}
	if report.Totals != (model.SalesTotals{
		GMVSatang: 335_000, Orders: 4, Units: 7, AverageOrderSatang: 83_750,
		RefundsSatang: 200_000, RefundCount: 1, CancelledOrders: 2,
	}) {
		t.Fatalf("totals = %+v", report.Totals)
	}
	// The legacy cancellation has no reason.
	if !slices.Equal(report.CancelReasons, []model.CancelReasonOrders{
		{Reason: model.CancelReasonExpired, Orders: 1}, {Reason: model.CancelReasonNotGiven, Orders: 1},
	}) {
		t.Fatalf("cancel reasons = %+v", report.CancelReasons)
	}
	if report.Points != (model.SalesPoints{
		Earned: 120, TakenBack: 15, Spent: 50, GivenBack: 15, Expired: 7, Outstanding: 43, Owed: 4,
	}) {
		t.Fatalf("points = %+v", report.Points)
	}
	if report.Commission != (model.SalesCommission{SalesSatang: 5_000, ReversalsSatang: -5_000}) {
		t.Fatalf("commission = %+v", report.Commission)
	}
	if len(report.TopSellers) != 2 ||
		report.TopSellers[0] != (model.SalesTopSeller{SellerID: model.ID(sellerB.Hex()), SellerName: "Chair Shop", GMVSatang: 205_000, Orders: 2, Units: 2}) ||
		report.TopSellers[1] != (model.SalesTopSeller{SellerID: model.ID(sellerA.Hex()), SellerName: "Lamp Shop", GMVSatang: 130_000, Orders: 2, Units: 5}) {
		t.Fatalf("top sellers = %+v", report.TopSellers)
	}
	if len(report.TopProducts) != 3 ||
		report.TopProducts[0] != (model.SalesTopProduct{ProductID: model.ID(chair.Hex()), Name: "Chair", SellerName: "Chair Shop", SalesSatang: 200_000, Units: 1, Orders: 1}) ||
		report.TopProducts[1] != (model.SalesTopProduct{ProductID: model.ID(lamp.Hex()), Name: "Lamp", SellerName: "Lamp Shop", SalesSatang: 130_000, Units: 5, Orders: 2}) ||
		report.TopProducts[2].Name != "Pen" {
		t.Fatalf("top products = %+v", report.TopProducts)
	}

	// The default is the 30 days ending today in Bangkok.
	defaultRange := server.request(t, http.MethodGet, "/api/v1/admin/sales", admin.Token, "", nil)
	requireSuccess(t, defaultRange, http.StatusOK)
	var recent model.AdminSalesReport
	decodeJSON(t, defaultRange.Data, &recent)
	today := time.Now().In(time.FixedZone("ICT", 7*60*60)).Format("2006-01-02")
	if len(recent.Daily) != 30 || recent.To != today {
		t.Fatalf("default range = %s..%s (%d days), want ending %s", recent.From, recent.To, len(recent.Daily), today)
	}

	requireError(t, server.request(t, http.MethodGet, "/api/v1/admin/sales?from=2026-12-03&to=2026-12-01", admin.Token, "", nil),
		http.StatusBadRequest, "invalid_sales_range")
	requireError(t, server.request(t, http.MethodGet, "/api/v1/admin/sales?from=2025-01-01&to=2026-01-02", admin.Token, "", nil),
		http.StatusBadRequest, "invalid_sales_range")
	requireError(t, server.request(t, http.MethodGet, "/api/v1/admin/sales", customer.Token, "", nil),
		http.StatusForbidden, "forbidden")
}

// TestAdminSalesReportFollowsCheckoutAndDelivery runs a real checkout,
// payment and delivery and reads the sale and its commission back.
func TestAdminSalesReportFollowsCheckoutAndDelivery(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(cfg *config.Config) {
		cfg.PlatformCommissionBPS = 500
	})
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	deliveredOrder(t, server, seller, customer, "sales-report", 1000)

	today := time.Now().In(time.FixedZone("ICT", 7*60*60)).Format("2006-01-02")
	response := server.request(t, http.MethodGet, "/api/v1/admin/sales?from="+today+"&to="+today, admin.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var report model.AdminSalesReport
	decodeJSON(t, response.Data, &report)
	if report.Totals.GMVSatang != 100_000 || report.Totals.Orders != 1 || report.Totals.Units != 1 ||
		report.Commission.SalesSatang != 5_000 || report.Totals.CommissionSatang != 5_000 {
		t.Fatalf("report = %+v", report)
	}
	if len(report.TopSellers) != 1 || report.TopSellers[0].SellerID != seller.User.ID ||
		len(report.TopProducts) != 1 || report.TopProducts[0].Name != "Payout sales-report" ||
		report.TopProducts[0].SalesSatang != 100_000 {
		t.Fatalf("top lists = %+v / %+v", report.TopSellers, report.TopProducts)
	}
}
