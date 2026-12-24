package usecase

import (
	"context"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// maxLineQuantity is the most units one cart line can be set to.
const maxLineQuantity = 99

// SaveForLater moves a cart line to the saved list. The cart and the list are
// one document, so a line is never in both or lost in between.
func (u *CartUsecase) SaveForLater(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
) (*model.Cart, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	cart.Items = normalizeCartItems(cart.Items)
	index := slices.IndexFunc(cart.Items, func(item model.CartItem) bool {
		return item.ProductID == productID && item.VariantID == variantID
	})
	if index < 0 {
		return nil, domain.ErrCartItemNotFound
	}
	item := cart.Items[index]
	saved := model.SavedCartItem{
		ProductID: productID, VariantID: variantID, VariantName: item.VariantName,
		SellerID: item.SellerID, SellerName: item.SellerName, Name: item.Name,
		PriceSatang: item.PriceSatang, RegularPriceSatang: item.RegularPriceSatang,
		Image: item.Image, Quantity: item.Quantity, SavedAt: time.Now().UTC(),
	}
	if earlier := savedIndex(cart, productID, variantID); earlier >= 0 {
		saved.Quantity = min(saved.Quantity+cart.SavedItems[earlier].Quantity, maxLineQuantity)
		cart.SavedItems = slices.Delete(cart.SavedItems, earlier, earlier+1)
	} else if len(cart.SavedItems) >= model.MaxSavedCartItems {
		return nil, domain.ErrSavedItemsFull
	}
	cart.Items = slices.Delete(cart.Items, index, index+1)
	cart.SavedItems = slices.Insert(cart.SavedItems, 0, saved)
	if err := u.refreshSaved(ctx, cart.SavedItems); err != nil {
		return nil, err
	}
	return u.persist(ctx, cart)
}

// MoveToCart puts a saved line back into the cart at today's price, with as
// many of its units as the stock allows. A line that cannot be bought stays
// on the list.
func (u *CartUsecase) MoveToCart(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
) (*model.Cart, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	index := savedIndex(cart, productID, variantID)
	if index < 0 {
		return nil, domain.ErrCartItemNotFound
	}
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	if product == nil {
		return nil, domain.ErrProductUnavailable
	}
	cart.Items = normalizeCartItems(cart.Items)
	added, reason, err := addUpTo(cart, product, variantID, cart.SavedItems[index].Quantity)
	switch {
	case err != nil:
		return nil, err
	case reason == model.BuyAgainUnavailable:
		return nil, domain.ErrProductUnavailable
	case added == 0:
		return nil, domain.ErrInsufficientStock
	}
	cart.SavedItems = slices.Delete(cart.SavedItems, index, index+1)
	return u.persist(ctx, cart)
}

// RemoveSaved deletes a saved line; one that is not there is fine.
func (u *CartUsecase) RemoveSaved(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
) (*model.Cart, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	index := savedIndex(cart, productID, variantID)
	if index < 0 {
		return cart, nil
	}
	cart.SavedItems = slices.Delete(cart.SavedItems, index, index+1)
	return u.persist(ctx, cart)
}

func savedIndex(cart *model.Cart, productID model.ID, variantID string) int {
	return slices.IndexFunc(cart.SavedItems, func(item model.SavedCartItem) bool {
		return item.ProductID == productID && item.VariantID == variantID
	})
}

// refreshSaved gives saved lines today's name, price and stock. A product or
// variant that is gone or sold out keeps what it last showed, with stock 0.
func (u *CartUsecase) refreshSaved(ctx context.Context, saved []model.SavedCartItem) error {
	if len(saved) == 0 {
		return nil
	}
	ids := make([]model.ID, len(saved))
	for i, item := range saved {
		ids[i] = item.ProductID
	}
	found, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return err
	}
	products := make(map[model.ID]*model.Product, len(found))
	for i := range found {
		products[found[i].ID] = &found[i]
	}
	for i := range saved {
		item := &saved[i]
		item.Stock = 0
		product := products[item.ProductID]
		if product == nil {
			continue
		}
		stock, ok := stockOf(product, item.VariantID)
		if !ok || stock <= 0 {
			continue
		}
		line, err := cartItemFromProduct(product, item.VariantID, item.Quantity)
		if err != nil {
			return err
		}
		item.Stock = stock
		item.Name, item.VariantName, item.Image = line.Name, line.VariantName, line.Image
		item.SellerID, item.SellerName = line.SellerID, line.SellerName
		item.PriceSatang, item.RegularPriceSatang = line.PriceSatang, line.RegularPriceSatang
	}
	return nil
}
