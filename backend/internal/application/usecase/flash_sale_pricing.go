package usecase

import (
	"context"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type activeFlashSales interface {
	ActiveForProducts(ctx context.Context, productIDs []model.ID, now time.Time) (map[model.ID]model.FlashSale, error)
}

// FlashSaleProducts reads products for shoppers with their running flash
// sale attached. Catalog, cart, coupon quotes and checkout all read through
// it, so a line is priced the same way everywhere; cartItemPrice applies
// the sale. A product its seller hid is missing here, like a deleted one.
// Writes and every other read pass through unchanged.
type FlashSaleProducts struct {
	domain.ProductRepository
	sales activeFlashSales
	now   func() time.Time
}

func NewFlashSaleProducts(products domain.ProductRepository, sales activeFlashSales) *FlashSaleProducts {
	return &FlashSaleProducts{ProductRepository: products, sales: sales, now: func() time.Time { return time.Now().UTC() }}
}

func (p *FlashSaleProducts) FindByID(ctx context.Context, id model.ID) (*model.Product, error) {
	product, err := p.ProductRepository.FindByID(ctx, id)
	if err != nil || product == nil || product.Hidden {
		return nil, err
	}
	if err := p.attach(ctx, []*model.Product{product}); err != nil {
		return nil, err
	}
	return product, nil
}

func (p *FlashSaleProducts) FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error) {
	products, err := p.ProductRepository.FindByIDs(ctx, ids)
	if err != nil {
		return nil, err
	}
	products = slices.DeleteFunc(products, func(product model.Product) bool { return product.Hidden })
	return products, p.attachAll(ctx, products)
}

func (p *FlashSaleProducts) FindPage(ctx context.Context, query model.ProductQuery) (*model.ProductPage, error) {
	page, err := p.ProductRepository.FindPage(ctx, query)
	if err != nil || page == nil {
		return page, err
	}
	return page, p.attachAll(ctx, page.Items)
}

func (p *FlashSaleProducts) PageBySeller(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.Product, model.PageMeta, error) {
	products, meta, err := p.ProductRepository.PageBySeller(ctx, sellerID, page)
	if err != nil {
		return nil, meta, err
	}
	return products, meta, p.attachAll(ctx, products)
}

func (p *FlashSaleProducts) attachAll(ctx context.Context, products []model.Product) error {
	pointers := make([]*model.Product, len(products))
	for i := range products {
		pointers[i] = &products[i]
	}
	return p.attach(ctx, pointers)
}

func (p *FlashSaleProducts) attach(ctx context.Context, products []*model.Product) error {
	if len(products) == 0 {
		return nil
	}
	ids := make([]model.ID, len(products))
	for i, product := range products {
		ids[i] = product.ID
	}
	sales, err := p.sales.ActiveForProducts(ctx, ids, p.now())
	if err != nil {
		return err
	}
	for _, product := range products {
		product.FlashSale = nil
		sale, ok := sales[product.ID]
		if !ok {
			continue
		}
		regular, err := productPriceSatang(product)
		if err != nil {
			return err
		}
		product.FlashSale = sale.Offer(regular)
	}
	return nil
}
