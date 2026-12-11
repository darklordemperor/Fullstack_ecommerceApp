package usecase

import (
	"context"
	"fmt"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type analyticsOrders struct {
	domain.OrderRepository
	bought    map[model.ID]int64
	requested []model.ID
}

func (o *analyticsOrders) SellerAnalytics(_ context.Context, _ model.ID, from, to time.Time) (*model.SellerAnalytics, error) {
	return &model.SellerAnalytics{From: from, To: to}, nil
}

func (o *analyticsOrders) SellerUnitsBought(
	_ context.Context,
	_ model.ID,
	productIDs []model.ID,
	_, _ time.Time,
) (map[model.ID]int64, error) {
	o.requested = productIDs
	return o.bought, nil
}

type analyticsProducts struct{ domain.ProductRepository }

func (analyticsProducts) CountBySeller(context.Context, model.ID, int) (int64, int64, error) {
	return 3, 1, nil
}

type analyticsReturns struct {
	domain.ReturnRepository
	rows []model.ProductReturnUnits
}

func (r analyticsReturns) ReturnedUnitsBySeller(context.Context, model.ID, time.Time, time.Time) ([]model.ProductReturnUnits, error) {
	return r.rows, nil
}

func TestAnalyticsReportReturnRatesAndReasonsPerProduct(t *testing.T) {
	lamp, shirt, mug := model.NewID(), model.NewID(), model.NewID()
	orders := &analyticsOrders{bought: map[model.ID]int64{lamp: 3, shirt: 40}}
	returns := analyticsReturns{rows: []model.ProductReturnUnits{
		{ProductID: lamp, Name: "Lamp", Reason: model.ReturnReasonDamaged, Units: 1},
		{ProductID: lamp, Name: "Lamp", Reason: model.ReturnReasonWrongItem, Units: 2},
		{ProductID: shirt, Name: "Shirt", Reason: model.ReturnReasonChangedMind, Units: 3},
		// Sold before the window's orders were counted: no rate to give.
		{ProductID: mug, Name: "Mug", Reason: model.ReturnReasonOther, Units: 1},
	}}
	sellers := NewSellerUsecase(analyticsProducts{}, orders).WithReturns(returns)

	analytics, err := sellers.Analytics(context.Background(), model.NewID(), time.Now().AddDate(0, 0, -30), time.Now())
	if err != nil {
		t.Fatal(err)
	}
	if analytics.UnitsReturned != 7 {
		t.Fatalf("units returned = %d, want 7", analytics.UnitsReturned)
	}
	if len(orders.requested) != 3 {
		t.Fatalf("units bought asked for %v, want the 3 returned products", orders.requested)
	}
	got := analytics.ReturnProducts
	if len(got) != 3 || got[0].ProductID != lamp || got[1].ProductID != shirt || got[2].ProductID != mug {
		t.Fatalf("order = %+v, want lamp (3 back), shirt (3 back, lower rate), mug", got)
	}
	if got[0].UnitsSold != 3 || got[0].ReturnRateBps != 10000 {
		t.Fatalf("lamp = %+v, want 3 of 3 sold back (100%%)", got[0])
	}
	if got[0].Reasons[0].Reason != model.ReturnReasonWrongItem || got[0].Reasons[0].Units != 2 {
		t.Fatalf("lamp reasons = %+v, want the most units first", got[0].Reasons)
	}
	if got[1].ReturnRateBps != 750 {
		t.Fatalf("shirt rate = %d bps, want 750 (3 of 40)", got[1].ReturnRateBps)
	}
	if got[2].UnitsSold != 0 || got[2].ReturnRateBps != 0 {
		t.Fatalf("mug = %+v, want no rate without units sold", got[2])
	}
}

func TestAnalyticsListAtMostTenReturnedProducts(t *testing.T) {
	rows := make([]model.ProductReturnUnits, 0, 12)
	for i := range 12 {
		rows = append(rows, model.ProductReturnUnits{
			ProductID: model.NewID(), Name: fmt.Sprintf("P%02d", i), Reason: model.ReturnReasonOther, Units: int64(i + 1),
		})
	}
	sellers := NewSellerUsecase(analyticsProducts{}, &analyticsOrders{}).WithReturns(analyticsReturns{rows: rows})
	analytics, err := sellers.Analytics(context.Background(), model.NewID(), time.Now().AddDate(0, 0, -1), time.Now())
	if err != nil {
		t.Fatal(err)
	}
	if len(analytics.ReturnProducts) != MaxReturnProducts || analytics.ReturnProducts[0].Name != "P11" {
		t.Fatalf("got %d products starting with %q, want 10 starting with the most returned",
			len(analytics.ReturnProducts), analytics.ReturnProducts[0].Name)
	}
	if analytics.UnitsReturned != 78 {
		t.Fatalf("units returned = %d, want all 78 counted even past the list", analytics.UnitsReturned)
	}
}

func TestReturnRateRoundsHalfUp(t *testing.T) {
	for _, tc := range []struct{ returned, sold, want int64 }{
		{1, 3, 3333}, {2, 3, 6667}, {1, 8, 1250}, {0, 5, 0}, {2, 0, 0},
	} {
		if got := returnRateBps(tc.returned, tc.sold); got != tc.want {
			t.Errorf("returnRateBps(%d, %d) = %d, want %d", tc.returned, tc.sold, got, tc.want)
		}
	}
}
