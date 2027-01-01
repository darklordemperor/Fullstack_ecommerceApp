package usecase

import (
	"context"
	"errors"
	"fmt"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type fakeSalesReport struct {
	window      model.SalesWindow
	limit       int
	orders      []model.SalesOrderDay
	cancelled   []model.SalesCountDay
	refunds     []model.SalesRefundDay
	commission  []model.SalesCommissionDay
	topSellers  []model.SalesTopSeller
	topProducts []model.SalesTopProduct
	shopReturns []model.SalesShopReturns
	err         error
}

func (f *fakeSalesReport) OrderSalesByDay(_ context.Context, w model.SalesWindow) ([]model.SalesOrderDay, error) {
	f.window = w
	return f.orders, f.err
}

func (f *fakeSalesReport) TopSellers(_ context.Context, _ model.SalesWindow, limit int) ([]model.SalesTopSeller, error) {
	f.limit = limit
	return f.topSellers, nil
}

func (f *fakeSalesReport) TopProducts(context.Context, model.SalesWindow, int) ([]model.SalesTopProduct, error) {
	return f.topProducts, nil
}

func (f *fakeSalesReport) CancelledOrdersByDay(context.Context, model.SalesWindow) ([]model.SalesCountDay, error) {
	return f.cancelled, nil
}

func (*fakeSalesReport) CancelReasons(context.Context, model.SalesWindow) ([]model.CancelReasonOrders, error) {
	return []model.CancelReasonOrders{}, nil
}

func (*fakeSalesReport) Points(context.Context, model.SalesWindow, time.Time) (model.SalesPoints, error) {
	return model.SalesPoints{Earned: 12, Outstanding: 30}, nil
}

func (f *fakeSalesReport) CompletedRefundsByDay(context.Context, model.SalesWindow) ([]model.SalesRefundDay, error) {
	return f.refunds, nil
}

func (f *fakeSalesReport) CommissionByDay(context.Context, model.SalesWindow) ([]model.SalesCommissionDay, error) {
	return f.commission, nil
}

func (f *fakeSalesReport) ShopReturns(context.Context, model.SalesWindow) ([]model.SalesShopReturns, error) {
	return append([]model.SalesShopReturns(nil), f.shopReturns...), nil
}

func TestParseSalesRangeDefaultsToThirtyBangkokDays(t *testing.T) {
	// 18:30 UTC on 9 Dec is already 10 Dec in Bangkok.
	now := time.Date(2026, 12, 9, 18, 30, 0, 0, time.UTC)
	r, err := ParseSalesRange("", "", now)
	if err != nil {
		t.Fatal(err)
	}
	if got := r.Last.Format(model.SalesReportDateLayout); got != "2026-12-10" {
		t.Fatalf("last = %s", got)
	}
	if got := r.First.Format(model.SalesReportDateLayout); got != "2026-11-11" {
		t.Fatalf("first = %s", got)
	}
	if r.Days() != 30 {
		t.Fatalf("days = %d", r.Days())
	}
	window := r.Window()
	if !window.From.Equal(time.Date(2026, 11, 10, 17, 0, 0, 0, time.UTC)) ||
		!window.To.Equal(time.Date(2026, 12, 10, 17, 0, 0, 0, time.UTC)) {
		t.Fatalf("window = %v .. %v", window.From, window.To)
	}
}

func TestParseSalesRangeBounds(t *testing.T) {
	now := time.Date(2026, 12, 9, 0, 0, 0, 0, time.UTC)
	valid := map[[2]string]int{
		{"2026-12-09", "2026-12-09"}: 1,
		{"2025-12-10", "2026-12-09"}: 365,
		{"2023-03-01", "2024-02-29"}: 366, // a leap year
	}
	for dates, days := range valid {
		r, err := ParseSalesRange(dates[0], dates[1], now)
		if err != nil || r.Days() != days {
			t.Fatalf("%v: days = %d, err = %v", dates, r.Days(), err)
		}
	}
	invalid := [][2]string{
		{"2026-12-09", ""},
		{"", "2026-12-09"},
		{"2026-12-10", "2026-12-09"},
		{"2023-03-01", "2024-03-01"}, // 367 days
		{"2026-1-5", "2026-01-09"},
		{"2026-02-30", "2026-03-01"},
		{"2026-12-01T00:00:00Z", "2026-12-09"},
		{"yesterday", "2026-12-09"},
	}
	for _, dates := range invalid {
		if _, err := ParseSalesRange(dates[0], dates[1], now); !errors.Is(err, domain.ErrInvalidSalesRange) {
			t.Fatalf("%v: err = %v", dates, err)
		}
	}
}

func TestAdminSalesReportFillsDaysAndSums(t *testing.T) {
	repo := &fakeSalesReport{
		orders: []model.SalesOrderDay{
			{Date: "2026-12-01", GMVSatang: 100_000, Orders: 2, Units: 3},
			{Date: "2026-12-03", GMVSatang: 50_001, Orders: 1, Units: 1},
			{Date: "2026-11-30", GMVSatang: 999, Orders: 9}, // outside: ignored
		},
		cancelled:  []model.SalesCountDay{{Date: "2026-12-02", Count: 4}},
		refunds:    []model.SalesRefundDay{{Date: "2026-12-03", AmountSatang: 20_000, Count: 1}},
		commission: []model.SalesCommissionDay{{Date: "2026-12-02", SalesSatang: 5_000, ReversalsSatang: -1_000}},
		topSellers: []model.SalesTopSeller{{SellerName: "Shop", GMVSatang: 150_001}},
	}
	usecase := NewAdminSalesUsecase(repo)
	report, err := usecase.Report(context.Background(), "2026-12-01", "2026-12-03")
	if err != nil {
		t.Fatal(err)
	}
	if report.From != "2026-12-01" || report.To != "2026-12-03" || report.Timezone != "Asia/Bangkok" {
		t.Fatalf("range = %s..%s %s", report.From, report.To, report.Timezone)
	}
	if !repo.window.From.Equal(time.Date(2026, 11, 30, 17, 0, 0, 0, time.UTC)) ||
		!repo.window.To.Equal(time.Date(2026, 12, 3, 17, 0, 0, 0, time.UTC)) {
		t.Fatalf("window = %v .. %v", repo.window.From, repo.window.To)
	}
	if report.Points != (model.SalesPoints{Earned: 12, Outstanding: 30}) {
		t.Fatalf("points = %+v", report.Points)
	}
	if repo.limit != model.SalesReportTopLimit {
		t.Fatalf("limit = %d", repo.limit)
	}
	if len(report.Daily) != 3 {
		t.Fatalf("daily = %+v", report.Daily)
	}
	want := []model.SalesDay{
		{Date: "2026-12-01", GMVSatang: 100_000, Orders: 2, Units: 3},
		{Date: "2026-12-02", CommissionSatang: 4_000, CancelledOrders: 4},
		{Date: "2026-12-03", GMVSatang: 50_001, Orders: 1, Units: 1, RefundsSatang: 20_000, RefundCount: 1},
	}
	for i, day := range want {
		if report.Daily[i] != day {
			t.Fatalf("day %d = %+v, want %+v", i, report.Daily[i], day)
		}
	}
	totals := report.Totals
	if totals.GMVSatang != 150_001 || totals.Orders != 3 || totals.Units != 4 ||
		totals.RefundsSatang != 20_000 || totals.RefundCount != 1 || totals.CancelledOrders != 4 {
		t.Fatalf("totals = %+v", totals)
	}
	// 1,500.01 / 3 = 500.0033 rounds to 50,000 satang.
	if totals.AverageOrderSatang != 50_000 {
		t.Fatalf("average = %d", totals.AverageOrderSatang)
	}
	if report.Commission != (model.SalesCommission{SalesSatang: 5_000, ReversalsSatang: -1_000, NetSatang: 4_000}) ||
		totals.CommissionSatang != 4_000 {
		t.Fatalf("commission = %+v, total %d", report.Commission, totals.CommissionSatang)
	}
	if len(report.TopSellers) != 1 || report.TopProducts == nil || len(report.TopProducts) != 0 {
		t.Fatalf("top lists = %+v %+v", report.TopSellers, report.TopProducts)
	}
}

func TestAdminSalesReportEmptyRangeAndErrors(t *testing.T) {
	repo := &fakeSalesReport{}
	usecase := NewAdminSalesUsecase(repo)
	usecase.now = func() time.Time { return time.Date(2026, 12, 9, 3, 0, 0, 0, time.UTC) }
	report, err := usecase.Report(context.Background(), "", "")
	if err != nil {
		t.Fatal(err)
	}
	if len(report.Daily) != 30 || report.Daily[29].Date != "2026-12-09" || report.Totals.AverageOrderSatang != 0 {
		t.Fatalf("report = %+v", report)
	}
	if report.TopSellers == nil || report.TopProducts == nil {
		t.Fatal("top lists must be empty arrays, not null")
	}

	if _, err := usecase.Report(context.Background(), "2026-12-09", ""); !errors.Is(err, domain.ErrInvalidSalesRange) {
		t.Fatalf("one date: %v", err)
	}
	repo.err = errors.New("boom")
	if _, err := usecase.Report(context.Background(), "", ""); err == nil || errors.Is(err, domain.ErrInvalidSalesRange) {
		t.Fatalf("repository error: %v", err)
	}
}

func TestAdminSalesReportRanksShopReturns(t *testing.T) {
	shops := []model.SalesShopReturns{
		{SellerName: "Mug Co", UnitsSold: 40, UnitsReturned: 3},
		{SellerName: "Lamp Co", UnitsSold: 3, UnitsReturned: 3},
		{SellerName: "Tiny Co", UnitsSold: 8, UnitsReturned: 1},
	}
	for i := range 10 {
		shops = append(shops, model.SalesShopReturns{SellerName: fmt.Sprintf("Shop %02d", i), UnitsSold: 100, UnitsReturned: 1})
	}
	sales := NewAdminSalesUsecase(&fakeSalesReport{shopReturns: shops})
	report, err := sales.Report(context.Background(), "2026-12-01", "2026-12-10")
	if err != nil {
		t.Fatal(err)
	}
	got := report.ShopReturns
	if len(got) != model.SalesReportTopLimit {
		t.Fatalf("listed %d shops, want the top %d", len(got), model.SalesReportTopLimit)
	}
	if got[0].SellerName != "Lamp Co" || got[0].ReturnRateBps != 10000 ||
		got[1].SellerName != "Mug Co" || got[1].ReturnRateBps != 750 ||
		got[2].SellerName != "Tiny Co" || got[2].ReturnRateBps != 1250 {
		t.Fatalf("order = %+v, want most returned first, then the higher rate", got[:3])
	}
	if report.Totals.UnitsReturned != 17 {
		t.Fatalf("units returned = %d, want 17 from every shop, listed or not", report.Totals.UnitsReturned)
	}
}
