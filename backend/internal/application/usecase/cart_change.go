package usecase

import (
	"context"
	"errors"
	"math/rand/v2"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// cartAttempts is how often a change starts over because the cart was changed
// elsewhere meanwhile, before the customer is asked to try again.
const cartAttempts = 12

// cartProducts are the products of a cart's lines, by id. One that is gone or
// hidden is missing.
type cartProducts map[model.ID]*model.Product

// loadCart reads the customer's cart with the products of all its lines, and
// of the ones about to be added, in one query.
func (u *CartUsecase) loadCart(
	ctx context.Context,
	userID model.ID,
	adding ...model.ID,
) (*model.Cart, cartProducts, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, nil, err
	}
	cart.Items = normalizeCartItems(cart.Items)
	ids := adding
	for _, item := range cart.Items {
		ids = append(ids, item.ProductID)
	}
	for _, item := range cart.SavedItems {
		ids = append(ids, item.ProductID)
	}
	products, err := u.productsByID(ctx, ids)
	return cart, products, err
}

func (u *CartUsecase) productsByID(ctx context.Context, ids []model.ID) (cartProducts, error) {
	products := make(cartProducts, len(ids))
	unique := make([]model.ID, 0, len(ids))
	for _, id := range ids {
		if _, seen := products[id]; !seen {
			products[id] = nil
			unique = append(unique, id)
		}
	}
	if len(unique) == 0 {
		return products, nil
	}
	found, err := u.products.FindByIDs(ctx, unique)
	if err != nil {
		return nil, err
	}
	for i := range found {
		products[found[i].ID] = &found[i]
	}
	return products, nil
}

// changeCart applies change to the customer's latest cart and stores it. The
// store refuses a cart that was changed elsewhere since it was read (another
// device, a checkout), and the change then starts over on the new one, so no
// change undoes another. Nothing is stored when change reports false.
func (u *CartUsecase) changeCart(
	ctx context.Context,
	userID model.ID,
	adding []model.ID,
	change func(cart *model.Cart, products cartProducts) (bool, error),
) (*model.Cart, error) {
	for attempt := 1; ; attempt++ {
		cart, products, err := u.loadCart(ctx, userID, adding...)
		if err != nil {
			return nil, err
		}
		changed, err := change(cart, products)
		if err != nil {
			return nil, err
		}
		if err := products.refresh(cart); err != nil {
			return nil, err
		}
		if !changed {
			return cart, nil
		}
		err = u.carts.Save(ctx, cart)
		if err == nil {
			return cart, nil
		}
		if !errors.Is(err, domain.ErrCartChanged) || attempt == cartAttempts {
			return nil, err
		}
		select {
		case <-ctx.Done():
			return nil, ctx.Err()
		case <-time.After(rand.N(time.Duration(attempt) * 4 * time.Millisecond)): // #nosec G404 -- spreads retries, no secret
		}
	}
}

// refresh gives every line today's name, price and image, and saved lines
// today's stock. A cart line that cannot be bought now stays as it was, so
// the rest of the cart still opens; such a saved line gets stock 0.
func (p cartProducts) refresh(cart *model.Cart) error {
	for i := range cart.Items {
		product := p[cart.Items[i].ProductID]
		if product == nil {
			continue
		}
		item, err := cartItemWithProductDetails(cart.Items[i], product)
		if errors.Is(err, domain.ErrVariantNotFound) || errors.Is(err, domain.ErrVariantRequired) {
			continue
		}
		if err != nil {
			return err
		}
		cart.Items[i] = item
	}
	return p.refreshSaved(cart.SavedItems)
}
