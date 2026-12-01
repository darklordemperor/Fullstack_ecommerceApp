package usecase

import (
	"context"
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
	return analytics, nil
}

// SellerUsecase serves a seller's own products, orders, and aggregate stats.
type SellerUsecase struct {
	products  domain.ProductRepository
	orders    domain.OrderRepository
	movements domain.InventoryMovementRepository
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
	page model.PageRequest,
) ([]model.Order, model.PageMeta, error) {
	return u.orders.PageBySeller(ctx, sellerID, page)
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
