package usecase

import (
	"context"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type forecastOrders struct {
	domain.OrderRepository
	sold     []model.SoldLine
	from, to time.Time
}

func (f *forecastOrders) SellerLinesSold(_ context.Context, _ model.ID, from, to time.Time) ([]model.SoldLine, error) {
	f.from, f.to = from, to
	return f.sold, nil
}

type forecastProducts struct {
	domain.ProductRepository
	products []model.Product
}

func (f *forecastProducts) FindByIDs(context.Context, []model.ID) ([]model.Product, error) {
	return f.products, nil
}

func TestStockForecast(t *testing.T) {
	now := time.Date(2027, 1, 1, 12, 0, 0, 0, time.UTC)
	old := now.AddDate(-1, 0, 0)
	product := func(name string, stock int, created time.Time) model.Product {
		return model.Product{ID: model.NewID(), Name: name, Stock: stock, CreatedAt: created}
	}
	slow := product("slow", 10, old)
	gone := product("sold out", 0, old)
	fresh := product("fresh", 10, now.Add(-4*24*time.Hour-time.Hour))
	hidden := product("hidden", 1, old)
	hidden.Hidden = true
	shirt := product("shirt", 50, old)
	shirt.Variants = []model.ProductVariant{
		{ID: "red", Name: "Red", Stock: 6, Active: true},
		{ID: "blue", Name: "Blue", Stock: 40, Active: true},
		{ID: "off", Name: "Off", Stock: 4},
	}
	orders := &forecastOrders{sold: []model.SoldLine{
		{ProductID: slow.ID, Units: 7},
		{ProductID: gone.ID, Units: 2},
		{ProductID: fresh.ID, Units: 10},
		{ProductID: hidden.ID, Units: 30},
		{ProductID: shirt.ID, VariantID: "red", Units: 60},
		{ProductID: shirt.ID, VariantID: "off", Units: 9},
		{ProductID: shirt.ID, Units: 9}, // sold before it had variants
		{ProductID: model.NewID(), Units: 5},
	}}
	seller := NewSellerUsecase(&forecastProducts{products: []model.Product{slow, gone, fresh, hidden, shirt}}, orders)

	page := model.PageRequest{Page: 1, Limit: 20}
	got, meta, err := seller.StockForecast(context.Background(), model.NewID(), page, now)
	if err != nil {
		t.Fatal(err)
	}
	want := []struct {
		name, variant string
		stock, inDays int
		left          int64
	}{
		{"sold out", "", 0, 30, 0},
		{"shirt", "Red", 6, 30, 3}, // two a day
		{"fresh", "", 10, 5, 5},    // on sale for five days
		{"slow", "", 10, 30, 42},   // 300/7, rounded down
	}
	if len(got) != len(want) || meta.Total != int64(len(want)) {
		t.Fatalf("forecast = %+v, meta %+v", got, meta)
	}
	for i, w := range want {
		g := got[i]
		if g.ProductName != w.name || g.VariantName != w.variant || g.Stock != w.stock ||
			g.SoldInDays != w.inDays || g.DaysLeft != w.left {
			t.Errorf("row %d = %+v, want %+v", i, g, w)
		}
	}
	if !orders.to.Equal(now) || !orders.from.Equal(now.AddDate(0, 0, -30)) {
		t.Errorf("sales read from %s to %s", orders.from, orders.to)
	}

	second, meta, err := seller.StockForecast(context.Background(), model.NewID(), model.PageRequest{Page: 2, Limit: 3}, now)
	if err != nil || len(second) != 1 || second[0].ProductName != "slow" || meta.HasNext || !meta.HasPrevious {
		t.Fatalf("second page = %+v, meta %+v, err %v", second, meta, err)
	}
	beyond, _, err := seller.StockForecast(context.Background(), model.NewID(), model.PageRequest{Page: 9, Limit: 3}, now)
	if err != nil || beyond == nil || len(beyond) != 0 {
		t.Fatalf("a page past the end = %+v, err %v", beyond, err)
	}
}
