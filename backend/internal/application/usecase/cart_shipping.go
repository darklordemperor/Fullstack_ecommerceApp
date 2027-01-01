package usecase

import (
	"context"
	"fmt"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// applyShipping adds each shop's delivery fee and dates to its order, and
// refuses the checkout when one of the shops is on holiday. Coupons discount
// merchandise only, so the fee is added after them; the free-shipping
// threshold compares the subtotal before discounts.
func (u *CartUsecase) applyShipping(ctx context.Context, orders []model.Order) error {
	rates, err := u.ratesFor(ctx, sellerIDsOf(orders))
	if err != nil {
		return err
	}
	now := time.Now()
	for i := range orders {
		rate := rates[orders[i].SellerID]
		if rate.HolidayUntil != "" {
			return domain.ErrShopOnHoliday
		}
		fee := rate.FeeFor(orders[i].SubtotalSatang)
		orders[i].ShippingCostSatang = fee
		orders[i].TotalSatang += fee
		orders[i].Total = satangToBaht(orders[i].TotalSatang)
		estimate := rate.Delivery.Estimate(now, "", rate.DaysOff)
		orders[i].EstimatedDeliveryFrom, orders[i].EstimatedDeliveryUntil = estimate.From, estimate.Until
		if estimate.ShipBy != "" {
			orders[i].ShipBy, orders[i].ShipAlert = estimate.ShipBy, model.ShipAlertShop
		}
	}
	return nil
}

func (u *CartUsecase) ratesFor(ctx context.Context, sellerIDs []model.ID) (map[model.ID]model.ShippingRate, error) {
	if u.shippingRates == nil || len(sellerIDs) == 0 {
		return map[model.ID]model.ShippingRate{}, nil
	}
	rates, err := u.shippingRates.ShippingRates(ctx, sellerIDs)
	if err != nil {
		return nil, fmt.Errorf("load shipping rates: %w", err)
	}
	return rates, nil
}

func sellerIDsOf(orders []model.Order) []model.ID {
	ids := make([]model.ID, 0, len(orders))
	for _, order := range orders {
		ids = append(ids, order.SellerID)
	}
	return ids
}

// QuoteShipping returns the delivery charges a checkout of lines would carry,
// grouped by shop like checkout groups orders.
func (u *CartUsecase) QuoteShipping(
	ctx context.Context,
	lines []model.CouponQuoteLineRequest,
) (*model.ShippingQuote, error) {
	if len(lines) == 0 || len(lines) > 100 {
		return nil, domain.ErrNoItemsSelected
	}
	productIDs := make([]model.ID, len(lines))
	for i, line := range lines {
		productID, err := model.IDFromHex(strings.TrimSpace(line.ProductID))
		if err != nil || line.Quantity <= 0 {
			return nil, domain.ErrInvalidProduct
		}
		productIDs[i] = productID
	}
	products, err := u.productsByID(ctx, productIDs)
	if err != nil {
		return nil, err
	}
	quotes := map[model.ID]*model.SellerShippingQuote{}
	order := make([]model.ID, 0)
	items := make([]model.CartItem, 0, len(lines))
	for i, line := range lines {
		product := products[productIDs[i]]
		if product == nil {
			return nil, domain.ErrProductUnavailable
		}
		item, err := cartItemFromProduct(product, strings.TrimSpace(line.VariantID), line.Quantity)
		if err != nil {
			return nil, err
		}
		quote := quotes[product.SellerID]
		if quote == nil {
			quote = &model.SellerShippingQuote{SellerID: product.SellerID, SellerName: product.SellerName}
			quotes[product.SellerID] = quote
			order = append(order, product.SellerID)
		}
		items = append(items, item)
	}
	bundles, err := bundlesFor(ctx, u.bundles, items)
	if err != nil {
		return nil, err
	}
	bundleDiscount := model.ApplyBundles(items, bundles)
	for _, item := range items {
		quotes[item.SellerID].SubtotalSatang += item.LineTotalSatang()
	}
	rates, err := u.ratesFor(ctx, order)
	if err != nil {
		return nil, err
	}
	result := &model.ShippingQuote{
		Sellers: make([]model.SellerShippingQuote, 0, len(order)), BundleDiscountSatang: bundleDiscount,
	}
	now := time.Now()
	for _, sellerID := range order {
		quote := quotes[sellerID]
		rate := rates[sellerID]
		quote.ShippingSatang = rate.FeeFor(quote.SubtotalSatang)
		quote.FreeShippingMinSatang = rate.FreeShippingMinSatang
		quote.HolidayUntil = rate.HolidayUntil
		estimate := rate.Delivery.Estimate(now, rate.HolidayUntil, rate.DaysOff)
		quote.EstimatedDeliveryFrom, quote.EstimatedDeliveryUntil = estimate.From, estimate.Until
		result.ShippingSatang += quote.ShippingSatang
		result.Sellers = append(result.Sellers, *quote)
	}
	return result, nil
}
