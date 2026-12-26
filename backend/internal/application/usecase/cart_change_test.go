package usecase

import (
	"context"
	"errors"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// changedCarts refuses the first saves, as if another device had changed the
// cart in between, and shows that change on the next read.
type changedCarts struct {
	buyAgainCarts
	refusals int
	other    model.CartItem
}

func (r *changedCarts) Save(ctx context.Context, cart *model.Cart) error {
	if r.refusals == 0 {
		return r.buyAgainCarts.Save(ctx, cart)
	}
	r.refusals--
	r.cart.Items = []model.CartItem{r.other}
	return domain.ErrCartChanged
}

func TestACartChangeStartsOverOnTheNewestCart(t *testing.T) {
	ctx, customer := context.Background(), model.NewID()
	mug := model.Product{ID: model.NewID(), Name: "Mug", PriceSatang: 15000, Stock: 3}
	lamp := model.Product{ID: model.NewID(), Name: "Lamp", PriceSatang: 40000, Stock: 3}
	carts := &changedCarts{refusals: 2, other: model.CartItem{ProductID: lamp.ID, Name: "Lamp", Quantity: 1}}
	carts.cart.UserID = customer
	uc := &CartUsecase{carts: carts, products: buyAgainProducts{products: []model.Product{mug, lamp}}}

	cart, err := uc.Add(ctx, customer, mug.ID, "", 1)
	if err != nil || len(cart.Items) != 2 || cart.Items[1].Quantity != 1 {
		t.Fatalf("cart %+v, err %v: want the other device's lamp and one mug", cart, err)
	}
	carts.refusals = cartAttempts
	if _, err := uc.Add(ctx, customer, mug.ID, "", 1); !errors.Is(err, domain.ErrCartChanged) {
		t.Fatalf("a cart that never stops changing: %v", err)
	}
}

func TestReadingTheCartStoresNothing(t *testing.T) {
	mug := model.Product{ID: model.NewID(), Name: "Mug", PriceSatang: 15000, Stock: 3}
	carts := &buyAgainCarts{cart: model.Cart{Items: []model.CartItem{{ProductID: mug.ID, Quantity: 1, PriceSatang: 9900}}}}
	uc := &CartUsecase{carts: carts, products: buyAgainProducts{products: []model.Product{mug}}}
	cart, err := uc.Get(context.Background(), model.NewID())
	if err != nil || cart.Items[0].PriceSatang != 15000 {
		t.Fatalf("cart %+v, err %v: want today's price", cart, err)
	}
	if carts.saves != 0 {
		t.Fatalf("reading the cart stored it %d times", carts.saves)
	}
}
