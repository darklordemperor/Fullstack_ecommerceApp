package usecase

import (
	"context"
	"errors"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// BuyAgain puts the products of a past order back into the customer's cart at
// today's price. What cannot be bought any more is reported, not refused: the
// rest still goes in. Units already in the cart count towards the stock.
func (u *CartUsecase) BuyAgain(ctx context.Context, userID, orderID model.ID) (*model.BuyAgainResult, error) {
	order, err := u.orders.FindByCustomerAndID(ctx, userID, orderID)
	if err != nil {
		return nil, err
	}
	if order == nil {
		return nil, domain.ErrNotFound
	}
	ids := make([]model.ID, 0, len(order.Items))
	for _, item := range order.Items {
		ids = append(ids, item.ProductID)
	}
	found, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return nil, err
	}
	products := make(map[model.ID]*model.Product, len(found))
	for i := range found {
		products[found[i].ID] = &found[i]
	}
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	cart.Items = normalizeCartItems(cart.Items)
	result := &model.BuyAgainResult{Lines: make([]model.BuyAgainLine, 0, len(order.Items))}
	for _, item := range order.Items {
		line := model.BuyAgainLine{
			ProductID: item.ProductID, Name: item.Name, VariantName: item.VariantName,
			Requested: item.Quantity, Reason: model.BuyAgainUnavailable,
		}
		if product := products[item.ProductID]; product != nil {
			line.Added, line.Reason, err = addUpTo(cart, product, item.VariantID, item.Quantity)
			if err != nil {
				return nil, err
			}
		}
		result.Added += line.Added
		result.Lines = append(result.Lines, line)
	}
	if result.Added == 0 {
		result.Cart = cart
		return result, nil
	}
	result.Cart, err = u.persist(ctx, cart)
	return result, err
}

// addUpTo adds as many units as the stock allows and says why not all.
func addUpTo(cart *model.Cart, product *model.Product, variantID string, wanted int) (int, string, error) {
	stock, ok := stockOf(product, variantID)
	if !ok {
		return 0, model.BuyAgainUnavailable, nil
	}
	index, inCart := -1, 0
	for i := range cart.Items {
		if cart.Items[i].ProductID == product.ID && cart.Items[i].VariantID == variantID {
			index, inCart = i, cart.Items[i].Quantity
		}
	}
	added := min(wanted, stock-inCart)
	if added <= 0 {
		return 0, model.BuyAgainSoldOut, nil
	}
	item, err := cartItemFromProduct(product, variantID, inCart+added)
	if errors.Is(err, domain.ErrVariantNotFound) || errors.Is(err, domain.ErrVariantRequired) {
		return 0, model.BuyAgainUnavailable, nil
	}
	if err != nil {
		return 0, "", err
	}
	if index >= 0 {
		cart.Items[index] = item
	} else {
		cart.Items = append(cart.Items, item)
	}
	if added < wanted {
		return added, model.BuyAgainFewerLeft, nil
	}
	return added, "", nil
}

// stockOf is false for a variant that is gone, or missing on a product that
// has got variants since.
func stockOf(product *model.Product, variantID string) (int, bool) {
	if len(product.Variants) == 0 {
		return product.Stock, variantID == ""
	}
	for _, variant := range product.Variants {
		if variant.ID == variantID && variant.Active {
			return variant.Stock, true
		}
	}
	return 0, false
}
