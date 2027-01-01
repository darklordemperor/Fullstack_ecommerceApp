package usecase

import (
	"context"
	"sort"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// SellerStats is the seller dashboard summary.
type SellerStats struct {
	TotalProducts int     `json:"total_products"`
	TotalOrders   int     `json:"total_orders"`
	TotalRevenue  float64 `json:"total_revenue"`
}

func (u *SellerUsecase) Analytics(
	ctx context.Context,
	sellerID model.ID,
	from, to time.Time,
) (*model.SellerAnalytics, error) {
	analytics, err := u.orders.SellerAnalytics(ctx, sellerID, from, to)
	if err != nil {
		return nil, err
	}
	total, lowStock, err := u.products.CountBySeller(ctx, sellerID, 5)
	if err != nil {
		return nil, err
	}
	analytics.TotalProducts = total
	analytics.LowStockProducts = lowStock
	analytics.ReturnProducts = []model.SellerProductReturns{}
	if u.returns != nil {
		if err := u.addReturns(ctx, analytics, sellerID, from, to); err != nil {
			return nil, err
		}
	}
	return analytics, nil
}

// MaxReturnProducts bounds the analytics list of most returned products.
const MaxReturnProducts = 10

// addReturns fills the window's return figures: per product, of the units
// bought in the window, how many came back and why. The most returned
// products come first (then the higher rate, then the name).
func (u *SellerUsecase) addReturns(
	ctx context.Context,
	analytics *model.SellerAnalytics,
	sellerID model.ID,
	from, to time.Time,
) error {
	rows, err := u.returns.ReturnedUnitsBySeller(ctx, sellerID, from, to)
	if err != nil {
		return err
	}
	byProduct := map[model.ID]*model.SellerProductReturns{}
	order := []model.ID{}
	for _, row := range rows {
		product, ok := byProduct[row.ProductID]
		if !ok {
			product = &model.SellerProductReturns{ProductID: row.ProductID, Name: row.Name, Reasons: []model.ReturnReasonUnits{}}
			byProduct[row.ProductID] = product
			order = append(order, row.ProductID)
		}
		product.UnitsReturned += row.Units
		product.Reasons = append(product.Reasons, model.ReturnReasonUnits{Reason: row.Reason, Units: row.Units})
		analytics.UnitsReturned += row.Units
	}
	if len(order) == 0 {
		return nil
	}
	bought, err := u.orders.SellerUnitsBought(ctx, sellerID, order, from, to)
	if err != nil {
		return err
	}
	products := make([]model.SellerProductReturns, 0, len(order))
	for _, id := range order {
		product := byProduct[id]
		product.UnitsSold = bought[id]
		product.ReturnRateBps = returnRateBps(product.UnitsReturned, product.UnitsSold)
		sort.SliceStable(product.Reasons, func(i, j int) bool {
			return product.Reasons[i].Units > product.Reasons[j].Units
		})
		products = append(products, *product)
	}
	sort.SliceStable(products, func(i, j int) bool {
		a, b := products[i], products[j]
		if a.UnitsReturned != b.UnitsReturned {
			return a.UnitsReturned > b.UnitsReturned
		}
		if a.ReturnRateBps != b.ReturnRateBps {
			return a.ReturnRateBps > b.ReturnRateBps
		}
		return a.Name < b.Name
	})
	if len(products) > MaxReturnProducts {
		products = products[:MaxReturnProducts]
	}
	analytics.ReturnProducts = products
	return nil
}

// returnRateBps is returned per 10,000 sold, rounded half up; 0 when none
// were sold (the window holds no units to compare with).
func returnRateBps(returned, sold int64) int64 {
	if sold <= 0 {
		return 0
	}
	return (returned*10000*2 + sold) / (sold * 2)
}

// SellerUsecase serves a seller's own products, orders, and aggregate stats.
type SellerUsecase struct {
	products  domain.ProductRepository
	orders    domain.OrderRepository
	movements domain.InventoryMovementRepository
	returns   domain.ReturnRepository
}

// WithReturns adds return rates and reasons to the analytics.
func (u *SellerUsecase) WithReturns(returns domain.ReturnRepository) *SellerUsecase {
	u.returns = returns
	return u
}

func (u *SellerUsecase) WithInventoryMovements(
	movements domain.InventoryMovementRepository,
) *SellerUsecase {
	u.movements = movements
	return u
}

func NewSellerUsecase(products domain.ProductRepository, orders domain.OrderRepository) *SellerUsecase {
	return &SellerUsecase{products: products, orders: orders}
}

func (u *SellerUsecase) Products(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.Product, model.PageMeta, error) {
	return u.products.PageBySeller(ctx, sellerID, page)
}

func (u *SellerUsecase) Orders(
	ctx context.Context,
	sellerID model.ID,
	query model.OrderListQuery,
) ([]model.Order, model.PageMeta, error) {
	return u.orders.PageBySeller(ctx, sellerID, query)
}

func (u *SellerUsecase) InventoryMovements(
	ctx context.Context,
	sellerID model.ID,
	page, limit int,
) (*model.InventoryMovementPage, error) {
	return u.movements.PageBySeller(ctx, sellerID, page, limit)
}

func (u *SellerUsecase) Stats(ctx context.Context, sellerID model.ID) (SellerStats, error) {
	products, err := u.products.FindBySeller(ctx, sellerID)
	if err != nil {
		return SellerStats{}, err
	}
	orders, err := u.orders.FindBySeller(ctx, sellerID)
	if err != nil {
		return SellerStats{}, err
	}
	return SellerStats{
		TotalProducts: len(products),
		TotalOrders:   len(orders),
		TotalRevenue:  sumOrderTotals(orders),
	}, nil
}

func sumOrderTotals(orders []model.Order) float64 {
	revenue := 0.0
	for _, order := range orders {
		if order.PaymentStatus != model.PaymentStatusPaid {
			continue
		}
		revenue += order.Total
	}
	return revenue
}
