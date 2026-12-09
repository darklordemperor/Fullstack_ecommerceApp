package usecase

import (
	"context"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type flashSaleProducts interface {
	FindByID(ctx context.Context, id model.ID) (*model.Product, error)
	FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error)
}

// FlashSaleUsecase lets approved sellers schedule and cancel flash sales on
// their products, lists running sales for shoppers and all sales for admins.
// Admin cancellation is audited through AdminUsecase.CancelFlashSaleAs.
type FlashSaleUsecase struct {
	sales    domain.FlashSaleRepository
	products flashSaleProducts
	outbox   domain.NotificationOutboxRepository
	tx       domain.TransactionManager
	now      func() time.Time
}

// WithWishlistAlerts notifies the product's wishlisters when a new sale
// starts; the sale and its alert are written together.
func (u *FlashSaleUsecase) WithWishlistAlerts(
	outbox domain.NotificationOutboxRepository,
	tx domain.TransactionManager,
) *FlashSaleUsecase {
	u.outbox, u.tx = outbox, tx
	return u
}

// NewFlashSaleUsecase takes products read through FlashSaleProducts, so
// the shopper listing shows sale prices.
func NewFlashSaleUsecase(sales domain.FlashSaleRepository, products flashSaleProducts) *FlashSaleUsecase {
	return &FlashSaleUsecase{sales: sales, products: products, now: func() time.Time { return time.Now().UTC() }}
}

// Create schedules a sale on one of the seller's products.
func (u *FlashSaleUsecase) Create(
	ctx context.Context,
	sellerID model.ID,
	req model.FlashSaleRequest,
) (*model.FlashSaleView, error) {
	now := u.now()
	if !validFlashSale(req, now) {
		return nil, domain.ErrInvalidFlashSale
	}
	productID, err := model.IDFromHex(req.ProductID)
	if err != nil {
		return nil, domain.ErrInvalidFlashSale
	}
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	// Another seller's product is reported as missing.
	if product == nil || product.SellerID != sellerID {
		return nil, domain.ErrNotFound
	}
	startsAt, endsAt := req.StartsAt.UTC(), req.EndsAt.UTC()
	if startsAt.Before(now) {
		startsAt = now
	}
	overlap, err := u.sales.HasOverlap(ctx, productID, startsAt, endsAt)
	if err != nil {
		return nil, err
	}
	if overlap {
		return nil, domain.ErrFlashSaleOverlap
	}
	sale := &model.FlashSale{
		SellerID: sellerID, ProductID: productID, ProductName: product.Name,
		DiscountPercent: req.DiscountPercent, QuantityLimit: req.QuantityLimit,
		RemainingUnits: req.QuantityLimit, PerCustomerLimit: req.PerCustomerLimit,
		StartsAt: startsAt, EndsAt: endsAt, CreatedAt: now, UpdatedAt: now,
	}
	create := func(writeCtx context.Context) error {
		if err := u.sales.Create(writeCtx, sale); err != nil {
			return err
		}
		if u.outbox == nil {
			return nil
		}
		// Delivered when the sale starts; the fanout worker skips it if the
		// sale was cancelled, sold out or ended by then.
		return u.outbox.Enqueue(writeCtx, &model.NotificationOutboxEvent{
			EventKey:    "flash_sale:" + sale.ID.Hex(),
			SellerID:    sellerID,
			Type:        model.NotificationTypeWishlistFlashSale,
			Title:       "Flash sale on your wishlist",
			Body:        fmt.Sprintf("%s is %d%% off for a limited time.", product.Name, sale.DiscountPercent),
			AvailableAt: startsAt,
			Data: map[string]string{
				"product_id":    productID.Hex(),
				"flash_sale_id": sale.ID.Hex(),
			},
		})
	}
	if u.tx != nil {
		err = u.tx.WithinTransaction(ctx, create)
	} else {
		err = create(ctx)
	}
	if err != nil {
		return nil, err
	}
	return u.view(*sale), nil
}

// validFlashSale checks the request against the model's limits. A start a
// few minutes in the past means "now" from a client with a slow clock.
func validFlashSale(req model.FlashSaleRequest, now time.Time) bool {
	duration := req.EndsAt.Sub(req.StartsAt)
	return req.DiscountPercent >= model.FlashSaleMinDiscountPercent &&
		req.DiscountPercent <= model.FlashSaleMaxDiscountPercent &&
		req.QuantityLimit >= 1 && req.QuantityLimit <= model.FlashSaleMaxUnits &&
		req.PerCustomerLimit >= 1 && req.PerCustomerLimit <= model.FlashSaleMaxPerCustomer &&
		req.PerCustomerLimit <= req.QuantityLimit &&
		!req.StartsAt.IsZero() && !req.EndsAt.IsZero() &&
		!req.StartsAt.Before(now.Add(-model.FlashSaleStartGracePeriod)) &&
		!req.StartsAt.After(now.Add(model.FlashSaleMaxLeadTime)) &&
		duration >= model.FlashSaleMinDuration && duration <= model.FlashSaleMaxDuration
}

func (u *FlashSaleUsecase) SellerSales(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.FlashSaleView, model.PageMeta, error) {
	sales, meta, err := u.sales.PageBySeller(ctx, sellerID, page)
	if err != nil {
		return nil, meta, err
	}
	return u.views(sales), meta, nil
}

// SellerCancel stops one of the seller's sales that has not ended.
func (u *FlashSaleUsecase) SellerCancel(
	ctx context.Context,
	sellerID, saleID model.ID,
) (*model.FlashSaleView, error) {
	sale, err := u.sales.FindByID(ctx, saleID)
	if err != nil {
		return nil, err
	}
	if sale == nil || sale.SellerID != sellerID {
		return nil, domain.ErrNotFound
	}
	cancelled, err := u.sales.Cancel(ctx, saleID, sellerID, u.now())
	if err != nil {
		return nil, err
	}
	if !cancelled {
		return nil, domain.ErrFlashSaleFinished
	}
	updated, err := u.sales.FindByID(ctx, saleID)
	if err != nil {
		return nil, err
	}
	if updated == nil {
		return nil, domain.ErrNotFound
	}
	return u.view(*updated), nil
}

func (u *FlashSaleUsecase) AdminSales(
	ctx context.Context,
	status string,
	page model.PageRequest,
) ([]model.FlashSaleView, model.PageMeta, error) {
	sales, meta, err := u.sales.PageAdmin(ctx, status, u.now(), page)
	if err != nil {
		return nil, meta, err
	}
	return u.views(sales), meta, nil
}

// ActiveProducts lists the products on sale now, the sale ending soonest
// first, each with its flash_sale offer.
func (u *FlashSaleUsecase) ActiveProducts(
	ctx context.Context,
	page model.PageRequest,
) ([]model.Product, model.PageMeta, error) {
	sales, meta, err := u.sales.PageActive(ctx, u.now(), page)
	if err != nil {
		return nil, meta, err
	}
	ids := make([]model.ID, len(sales))
	for i, sale := range sales {
		ids[i] = sale.ProductID
	}
	products, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return nil, meta, err
	}
	byID := make(map[model.ID]model.Product, len(products))
	for _, product := range products {
		byID[product.ID] = product
	}
	ordered := make([]model.Product, 0, len(sales))
	for _, id := range ids {
		// A product deleted during its sale, or whose sale sold out between
		// the two reads, is left out.
		if product, ok := byID[id]; ok && product.FlashSale != nil {
			ordered = append(ordered, product)
		}
	}
	return ordered, meta, nil
}

func (u *FlashSaleUsecase) view(sale model.FlashSale) *model.FlashSaleView {
	return &model.FlashSaleView{FlashSale: sale, Status: sale.StatusAt(u.now())}
}

func (u *FlashSaleUsecase) views(sales []model.FlashSale) []model.FlashSaleView {
	views := make([]model.FlashSaleView, len(sales))
	for i, sale := range sales {
		views[i] = *u.view(sale)
	}
	return views
}
