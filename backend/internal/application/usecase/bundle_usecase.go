package usecase

import (
	"context"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// bundleSource finds the bundles that any of the products belongs to.
type bundleSource interface {
	WithProducts(ctx context.Context, productIDs []model.ID) ([]model.ProductBundle, error)
}

// bundlesFor reads the bundles the lines could complete.
func bundlesFor(ctx context.Context, source bundleSource, items []model.CartItem) ([]model.ProductBundle, error) {
	seen := make(map[model.ID]bool, len(items))
	ids := make([]model.ID, 0, len(items))
	for _, item := range items {
		if !seen[item.ProductID] {
			seen[item.ProductID] = true
			ids = append(ids, item.ProductID)
		}
	}
	if source == nil || len(ids) < model.BundleMinProducts {
		return nil, nil
	}
	bundles, err := source.WithProducts(ctx, ids)
	if err != nil {
		return nil, fmt.Errorf("load bundles: %w", err)
	}
	return bundles, nil
}

// BundleUsecase lets shops sell products together for less.
type BundleUsecase struct {
	bundles domain.ProductBundleRepository
	// stored reads the shop's products as they are; shown reads what
	// shoppers may see, with its flash sales.
	stored productsByID
	shown  productsByID
}

func NewBundleUsecase(bundles domain.ProductBundleRepository, stored, shown productsByID) *BundleUsecase {
	return &BundleUsecase{bundles: bundles, stored: stored, shown: shown}
}

// Mine lists the shop's bundles, newest first. Products deleted since are
// left out of products; such a bundle is never complete.
func (u *BundleUsecase) Mine(ctx context.Context, sellerID model.ID) ([]model.SellerBundle, error) {
	bundles, err := u.bundles.BySeller(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	ids := []model.ID{}
	for _, bundle := range bundles {
		ids = append(ids, bundle.ProductIDs...)
	}
	cards, err := cardsOf(ctx, u.stored, sellerID, ids)
	if err != nil {
		return nil, err
	}
	mine := make([]model.SellerBundle, len(bundles))
	for i, bundle := range bundles {
		mine[i] = sellerBundle(bundle, cards)
	}
	return mine, nil
}

func sellerBundle(bundle model.ProductBundle, cards map[model.ID]model.ProductCard) model.SellerBundle {
	result := model.SellerBundle{ProductBundle: bundle, Products: []model.ProductCard{}}
	for _, id := range bundle.ProductIDs {
		if card, ok := cards[id]; ok {
			result.Products = append(result.Products, card)
		}
	}
	return result
}

// Create offers a bundle of the shop's own products.
func (u *BundleUsecase) Create(
	ctx context.Context, sellerID model.ID, req model.ProductBundleRequest,
) (*model.SellerBundle, error) {
	bundle, ok := model.ProductBundle{
		ID: model.NewID(), SellerID: sellerID, Name: req.Name, ProductIDs: req.ProductIDs,
		DiscountPercent: req.DiscountPercent, CreatedAt: time.Now().UTC(),
	}.Clean()
	if !ok {
		return nil, domain.ErrInvalidBundle
	}
	cards, err := cardsOf(ctx, u.stored, sellerID, bundle.ProductIDs)
	if err != nil {
		return nil, err
	}
	if len(cards) != len(bundle.ProductIDs) {
		return nil, domain.ErrInvalidBundle
	}
	count, err := u.bundles.CountBySeller(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	if count >= model.BundlesPerShop {
		return nil, domain.ErrBundleLimit
	}
	if err := u.bundles.Create(ctx, &bundle); err != nil {
		return nil, err
	}
	created := sellerBundle(bundle, cards)
	return &created, nil
}

// Remove ends the shop's bundle. Placed orders keep their price.
func (u *BundleUsecase) Remove(ctx context.Context, sellerID, id model.ID) error {
	removed, err := u.bundles.Delete(ctx, id, sellerID)
	if err != nil {
		return err
	}
	if !removed {
		return domain.ErrNotFound
	}
	return nil
}

// OfProduct lists the bundles of a product that can be bought now: every
// product is on sale, in stock and without a flash sale.
func (u *BundleUsecase) OfProduct(ctx context.Context, productID model.ID) ([]model.BundleOffer, error) {
	bundles, err := u.bundles.WithProducts(ctx, []model.ID{productID})
	if err != nil || len(bundles) == 0 {
		return []model.BundleOffer{}, err
	}
	ids := []model.ID{}
	for _, bundle := range bundles {
		ids = append(ids, bundle.ProductIDs...)
	}
	products, err := u.shown.FindByIDs(ctx, ids)
	if err != nil {
		return nil, err
	}
	byID := make(map[model.ID]*model.Product, len(products))
	for i := range products {
		byID[products[i].ID] = &products[i]
	}
	offers := make([]model.BundleOffer, 0, len(bundles))
	for _, bundle := range bundles {
		if offer, ok := bundleOffer(bundle, byID); ok {
			offers = append(offers, offer)
		}
	}
	return offers, nil
}

func bundleOffer(bundle model.ProductBundle, products map[model.ID]*model.Product) (model.BundleOffer, bool) {
	offer := model.BundleOffer{
		ID: bundle.ID, Name: bundle.Name, DiscountPercent: bundle.DiscountPercent,
		Products: make([]model.ProductCard, 0, len(bundle.ProductIDs)),
	}
	for _, id := range bundle.ProductIDs {
		product := products[id]
		if product == nil || product.Stock <= 0 || product.FlashSale != nil {
			return offer, false
		}
		offer.Products = append(offer.Products, product.Card())
		offer.RegularSatang += product.PriceSatang
		offer.PriceSatang += model.FlashSalePrice(product.PriceSatang, bundle.DiscountPercent)
		offer.HasOptions = offer.HasOptions || len(product.Variants) > 0
	}
	return offer, true
}
