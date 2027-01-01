package usecase

import (
	"cmp"
	"context"
	"slices"
	"time"

	"ecommerce/backend/internal/domain/model"
)

// StockForecast lists about how many days the stock of each product and
// variant lasts at the pace of the last model.StockForecastDays days, the
// first to run out first. What did not sell in that time, is hidden or is
// switched off has no pace and is left out.
func (u *SellerUsecase) StockForecast(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
	now time.Time,
) ([]model.StockForecast, model.PageMeta, error) {
	sold, err := u.orders.SellerLinesSold(ctx, sellerID, now.AddDate(0, 0, -model.StockForecastDays), now)
	if err != nil {
		return nil, model.PageMeta{}, err
	}
	ids := make([]model.ID, 0, len(sold))
	for _, line := range sold {
		if !slices.Contains(ids, line.ProductID) {
			ids = append(ids, line.ProductID)
		}
	}
	products := map[model.ID]model.Product{}
	if len(ids) > 0 {
		found, err := u.products.FindByIDs(ctx, ids)
		if err != nil {
			return nil, model.PageMeta{}, err
		}
		for _, product := range found {
			products[product.ID] = product
		}
	}
	forecasts := make([]model.StockForecast, 0, len(sold))
	for _, line := range sold {
		product, ok := products[line.ProductID]
		if !ok || product.Hidden || line.Units <= 0 {
			continue
		}
		if forecast, ok := forecastLine(product, line, now); ok {
			forecasts = append(forecasts, forecast)
		}
	}
	slices.SortFunc(forecasts, func(a, b model.StockForecast) int {
		return cmp.Or(
			cmp.Compare(a.DaysLeft, b.DaysLeft),
			cmp.Compare(b.UnitsSold, a.UnitsSold),
			cmp.Compare(a.ProductName, b.ProductName),
			cmp.Compare(a.ProductID.Hex(), b.ProductID.Hex()),
			cmp.Compare(a.VariantID, b.VariantID),
		)
	})
	total := len(forecasts)
	start := min(int(page.Skip()), total)
	return forecasts[start:min(start+page.Limit, total)], model.NewPageMeta(page, int64(total)), nil
}

// forecastLine reports false for a variant that is gone or switched off, and
// for old sales without a variant of a product that has variants now.
func forecastLine(product model.Product, line model.SoldLine, now time.Time) (model.StockForecast, bool) {
	forecast := model.StockForecast{
		ProductID: product.ID, ProductName: product.Name, Stock: product.Stock,
		UnitsSold: line.Units, SoldInDays: model.StockForecastDays,
	}
	if len(product.Variants) > 0 || line.VariantID != "" {
		i := slices.IndexFunc(product.Variants, func(v model.ProductVariant) bool {
			return v.ID == line.VariantID && v.Active
		})
		if i < 0 {
			return model.StockForecast{}, false
		}
		variant := product.Variants[i]
		forecast.VariantID, forecast.VariantName, forecast.Stock = variant.ID, variant.Name, variant.Stock
	}
	// A product on sale for five days sold its units in five days, not thirty.
	if age := int(now.Sub(product.CreatedAt).Hours()/24) + 1; age < forecast.SoldInDays {
		forecast.SoldInDays = max(age, 1)
	}
	forecast.DaysLeft = int64(max(forecast.Stock, 0)) * int64(forecast.SoldInDays) / line.Units
	return forecast, true
}
