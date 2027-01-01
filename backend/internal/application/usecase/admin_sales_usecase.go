package usecase

import (
	"context"
	"fmt"
	"sort"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// bangkokTime is Asia/Bangkok, a fixed UTC+7 offset (Thailand has no
// daylight saving), so the report does not depend on the host's tz database.
var bangkokTime = time.FixedZone(model.SalesReportTimezone, 7*60*60)

// AdminSalesUsecase builds the admin sales dashboard for a range of Bangkok
// calendar days.
type AdminSalesUsecase struct {
	sales domain.SalesReportRepository
	now   func() time.Time
}

func NewAdminSalesUsecase(sales domain.SalesReportRepository) *AdminSalesUsecase {
	return &AdminSalesUsecase{sales: sales, now: time.Now}
}

// SalesRange is an inclusive range of Bangkok calendar days.
type SalesRange struct {
	First time.Time // Bangkok midnight of the first day
	Last  time.Time // Bangkok midnight of the last day
}

// Days is the number of calendar days in the range.
func (r SalesRange) Days() int {
	return int(r.Last.Sub(r.First)/(24*time.Hour)) + 1
}

// Window is the UTC half-open interval the range covers.
func (r SalesRange) Window() model.SalesWindow {
	return model.SalesWindow{From: r.First.UTC(), To: r.Last.AddDate(0, 0, 1).UTC()}
}

// ParseSalesRange reads inclusive YYYY-MM-DD Bangkok dates. With neither
// date it is the SalesReportDefaultDays days ending today in Bangkok; one
// date alone, a malformed date, from after to, or more than
// SalesReportMaxDays days is ErrInvalidSalesRange.
func ParseSalesRange(from, to string, now time.Time) (SalesRange, error) {
	if from == "" && to == "" {
		local := now.In(bangkokTime)
		last := time.Date(local.Year(), local.Month(), local.Day(), 0, 0, 0, 0, bangkokTime)
		return SalesRange{First: last.AddDate(0, 0, 1-model.SalesReportDefaultDays), Last: last}, nil
	}
	first, err := parseSalesDate(from)
	if err != nil {
		return SalesRange{}, err
	}
	last, err := parseSalesDate(to)
	if err != nil {
		return SalesRange{}, err
	}
	r := SalesRange{First: first, Last: last}
	if last.Before(first) || r.Days() > model.SalesReportMaxDays {
		return SalesRange{}, domain.ErrInvalidSalesRange
	}
	return r, nil
}

func parseSalesDate(raw string) (time.Time, error) {
	if len(raw) != len(model.SalesReportDateLayout) {
		return time.Time{}, domain.ErrInvalidSalesRange
	}
	parsed, err := time.ParseInLocation(model.SalesReportDateLayout, raw, bangkokTime)
	if err != nil {
		return time.Time{}, domain.ErrInvalidSalesRange
	}
	return parsed, nil
}

// Report aggregates paid orders, top sellers and products, cancellations,
// completed refunds and ledger commission for the range, with a row for
// every day.
func (u *AdminSalesUsecase) Report(ctx context.Context, from, to string) (*model.AdminSalesReport, error) {
	r, err := ParseSalesRange(from, to, u.now())
	if err != nil {
		return nil, err
	}
	window := r.Window()

	report := &model.AdminSalesReport{
		From:     r.First.Format(model.SalesReportDateLayout),
		To:       r.Last.Format(model.SalesReportDateLayout),
		Timezone: model.SalesReportTimezone,
		Daily:    make([]model.SalesDay, 0, r.Days()),
	}
	index := make(map[string]int, r.Days())
	for day := r.First; !day.After(r.Last); day = day.AddDate(0, 0, 1) {
		date := day.Format(model.SalesReportDateLayout)
		index[date] = len(report.Daily)
		report.Daily = append(report.Daily, model.SalesDay{Date: date})
	}
	dayOf := func(date string) *model.SalesDay {
		if i, ok := index[date]; ok {
			return &report.Daily[i]
		}
		return nil
	}

	var (
		orders     []model.SalesOrderDay
		cancelled  []model.SalesCountDay
		refunds    []model.SalesRefundDay
		commission []model.SalesCommissionDay
		returns    []model.SalesShopReturns
	)
	// The parts do not depend on each other: together they take as long as
	// the slowest one.
	if err := inParallel(ctx,
		func(ctx context.Context) (err error) {
			orders, err = u.sales.OrderSalesByDay(ctx, window)
			return wrapped("sales by day", err)
		},
		func(ctx context.Context) (err error) {
			cancelled, err = u.sales.CancelledOrdersByDay(ctx, window)
			return wrapped("cancelled orders by day", err)
		},
		func(ctx context.Context) (err error) {
			report.CancelReasons, err = u.sales.CancelReasons(ctx, window)
			return wrapped("cancel reasons", err)
		},
		func(ctx context.Context) (err error) {
			report.Points, err = u.sales.Points(ctx, window, u.now().UTC())
			return wrapped("points", err)
		},
		func(ctx context.Context) (err error) {
			refunds, err = u.sales.CompletedRefundsByDay(ctx, window)
			return wrapped("refunds by day", err)
		},
		func(ctx context.Context) (err error) {
			commission, err = u.sales.CommissionByDay(ctx, window)
			return wrapped("commission by day", err)
		},
		func(ctx context.Context) (err error) {
			report.TopSellers, err = u.sales.TopSellers(ctx, window, model.SalesReportTopLimit)
			return wrapped("top sellers", err)
		},
		func(ctx context.Context) (err error) {
			report.TopProducts, err = u.sales.TopProducts(ctx, window, model.SalesReportTopLimit)
			return wrapped("top products", err)
		},
		func(ctx context.Context) (err error) {
			returns, err = u.sales.ShopReturns(ctx, window)
			return wrapped("shop returns", err)
		},
	); err != nil {
		return nil, err
	}
	for _, row := range orders {
		if day := dayOf(row.Date); day != nil {
			day.GMVSatang, day.Orders, day.Units = row.GMVSatang, row.Orders, row.Units
		}
	}
	for _, row := range cancelled {
		if day := dayOf(row.Date); day != nil {
			day.CancelledOrders = row.Count
		}
	}
	for _, row := range refunds {
		if day := dayOf(row.Date); day != nil {
			day.RefundsSatang, day.RefundCount = row.AmountSatang, row.Count
		}
	}
	for _, row := range commission {
		report.Commission.SalesSatang += row.SalesSatang
		report.Commission.ReversalsSatang += row.ReversalsSatang
		if day := dayOf(row.Date); day != nil {
			day.CommissionSatang = row.SalesSatang + row.ReversalsSatang
		}
	}
	report.Commission.NetSatang = report.Commission.SalesSatang + report.Commission.ReversalsSatang
	report.ShopReturns = rankShopReturns(returns, &report.Totals)
	if report.TopSellers == nil {
		report.TopSellers = []model.SalesTopSeller{}
	}
	if report.TopProducts == nil {
		report.TopProducts = []model.SalesTopProduct{}
	}

	totals := &report.Totals
	for _, day := range report.Daily {
		totals.GMVSatang += day.GMVSatang
		totals.Orders += day.Orders
		totals.Units += day.Units
		totals.RefundsSatang += day.RefundsSatang
		totals.RefundCount += day.RefundCount
		totals.CancelledOrders += day.CancelledOrders
	}
	totals.CommissionSatang = report.Commission.NetSatang
	if totals.Orders > 0 {
		// Rounded half up to the satang.
		totals.AverageOrderSatang = (totals.GMVSatang + totals.Orders/2) / totals.Orders
	}
	return report, nil
}

func wrapped(what string, err error) error {
	if err != nil {
		return fmt.Errorf("%s: %w", what, err)
	}
	return nil
}

// rankShopReturns ranks shops by units returned (then rate, then name), keeps
// the top list and adds every shop's returned units to the totals.
func rankShopReturns(shops []model.SalesShopReturns, totals *model.SalesTotals) []model.SalesShopReturns {
	for i := range shops {
		shops[i].ReturnRateBps = returnRateBps(shops[i].UnitsReturned, shops[i].UnitsSold)
		totals.UnitsReturned += shops[i].UnitsReturned
	}
	sort.SliceStable(shops, func(i, j int) bool {
		a, b := shops[i], shops[j]
		if a.UnitsReturned != b.UnitsReturned {
			return a.UnitsReturned > b.UnitsReturned
		}
		if a.ReturnRateBps != b.ReturnRateBps {
			return a.ReturnRateBps > b.ReturnRateBps
		}
		return a.SellerName < b.SellerName
	})
	if len(shops) > model.SalesReportTopLimit {
		shops = shops[:model.SalesReportTopLimit]
	}
	if shops == nil {
		shops = []model.SalesShopReturns{}
	}
	return shops
}
