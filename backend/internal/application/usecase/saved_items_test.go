package usecase

import (
	"context"
	"errors"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func (r buyAgainProducts) FindByID(_ context.Context, id model.ID) (*model.Product, error) {
	for i := range r.products {
		if r.products[i].ID == id {
			return &r.products[i], nil
		}
	}
	return nil, nil
}

func TestSaveForLaterAndBack(t *testing.T) {
	ctx, customer := context.Background(), model.NewID()
	mug := model.Product{ID: model.NewID(), Name: "Mug", PriceSatang: 15000, Stock: 3}
	carts := &buyAgainCarts{cart: model.Cart{UserID: customer, Items: []model.CartItem{
		{ProductID: mug.ID, Name: "Old mug", Quantity: 5, PriceSatang: 9900},
	}}}
	uc := &CartUsecase{carts: carts, products: buyAgainProducts{products: []model.Product{mug}}}

	cart, err := uc.SaveForLater(ctx, customer, mug.ID, "")
	if err != nil {
		t.Fatal(err)
	}
	if len(cart.Items) != 0 || len(cart.SavedItems) != 1 {
		t.Fatalf("cart %+v, saved %+v", cart.Items, cart.SavedItems)
	}
	if saved := cart.SavedItems[0]; saved.Quantity != 5 || saved.PriceSatang != 15000 || saved.Stock != 3 || saved.Name != "Mug" {
		t.Errorf("saved line = %+v, want today's name, price and stock", saved)
	}
	if _, err := uc.SaveForLater(ctx, customer, mug.ID, ""); !errors.Is(err, domain.ErrCartItemNotFound) {
		t.Errorf("saving a line that is not in the cart: %v", err)
	}

	// Two units went back into the cart meanwhile, so one is left.
	carts.cart.Items = []model.CartItem{{ProductID: mug.ID, Quantity: 2}}
	cart, err = uc.MoveToCart(ctx, customer, mug.ID, "")
	if err != nil {
		t.Fatal(err)
	}
	if len(cart.SavedItems) != 0 || len(cart.Items) != 1 || cart.Items[0].Quantity != 3 {
		t.Errorf("moved back: cart %+v, saved %+v", cart.Items, cart.SavedItems)
	}
}

func TestSavedLineStaysWhenItCannotBeBought(t *testing.T) {
	ctx, customer := context.Background(), model.NewID()
	soldOut := model.Product{ID: model.NewID(), Name: "Rug", PriceSatang: 90000}
	gone := model.NewID()
	carts := &buyAgainCarts{cart: model.Cart{UserID: customer, SavedItems: []model.SavedCartItem{
		{ProductID: soldOut.ID, Name: "Rug", Quantity: 1, Stock: 4}, {ProductID: gone, Name: "Clock", Quantity: 1, Stock: 4},
	}}}
	uc := &CartUsecase{carts: carts, products: buyAgainProducts{products: []model.Product{soldOut}}}
	if _, err := uc.MoveToCart(ctx, customer, soldOut.ID, ""); !errors.Is(err, domain.ErrInsufficientStock) {
		t.Errorf("sold out: %v", err)
	}
	if _, err := uc.MoveToCart(ctx, customer, gone, ""); !errors.Is(err, domain.ErrProductUnavailable) {
		t.Errorf("gone: %v", err)
	}
	cart, err := uc.Get(ctx, customer)
	if err != nil || len(cart.SavedItems) != 2 || cart.SavedItems[0].Stock != 0 || cart.SavedItems[1].Stock != 0 || cart.SavedItems[1].Name != "Clock" {
		t.Fatalf("saved = %+v, err %v", cart, err)
	}
	if cart, err = uc.RemoveSaved(ctx, customer, gone, ""); err != nil || len(cart.SavedItems) != 1 {
		t.Fatalf("after removing: %+v, err %v", cart, err)
	}
	if _, err = uc.RemoveSaved(ctx, customer, gone, ""); err != nil {
		t.Errorf("removing twice: %v", err)
	}
}

func TestSavedListIsLimited(t *testing.T) {
	ctx, customer := context.Background(), model.NewID()
	lamp, mug := model.NewID(), model.NewID()
	saved := make([]model.SavedCartItem, model.MaxSavedCartItems)
	for i := range saved {
		saved[i] = model.SavedCartItem{ProductID: model.NewID(), Quantity: 1}
	}
	saved[7].ProductID, saved[7].Quantity = lamp, 98
	carts := &buyAgainCarts{cart: model.Cart{UserID: customer, SavedItems: saved, Items: []model.CartItem{
		{ProductID: mug, Quantity: 1}, {ProductID: lamp, Quantity: 5},
	}}}
	uc := &CartUsecase{carts: carts, products: buyAgainProducts{}}
	if _, err := uc.SaveForLater(ctx, customer, mug, ""); !errors.Is(err, domain.ErrSavedItemsFull) {
		t.Errorf("a full list: %v", err)
	}
	cart, err := uc.SaveForLater(ctx, customer, lamp, "")
	if err != nil {
		t.Fatal(err)
	}
	if len(cart.SavedItems) != model.MaxSavedCartItems || cart.SavedItems[0].ProductID != lamp || cart.SavedItems[0].Quantity != maxLineQuantity {
		t.Errorf("a line saved before = %+v", cart.SavedItems[0])
	}
}

// A variant that sold out while in the cart must not lock the whole cart.
func TestCartOpensWithASoldOutVariant(t *testing.T) {
	ctx, customer := context.Background(), model.NewID()
	shirt := model.Product{ID: model.NewID(), Name: "Shirt", PriceSatang: 20000, Variants: []model.ProductVariant{
		{ID: "m", Name: "M", Active: true, PriceSatang: 21000},
	}}
	carts := &buyAgainCarts{cart: model.Cart{UserID: customer, Items: []model.CartItem{
		{ProductID: shirt.ID, VariantID: "m", Name: "Shirt", Quantity: 1, PriceSatang: 21000},
	}}}
	uc := &CartUsecase{carts: carts, products: buyAgainProducts{products: []model.Product{shirt}}}
	cart, err := uc.Get(ctx, customer)
	if err != nil || len(cart.Items) != 1 || cart.Items[0].PriceSatang != 21000 {
		t.Fatalf("cart = %+v, err %v", cart, err)
	}
}
