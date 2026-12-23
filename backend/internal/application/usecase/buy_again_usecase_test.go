package usecase

import (
	"context"
	"errors"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type buyAgainOrders struct {
	domain.OrderRepository
	order *model.Order
}

func (r buyAgainOrders) FindByCustomerAndID(_ context.Context, customerID, orderID model.ID) (*model.Order, error) {
	if r.order.CustomerID != customerID || r.order.ID != orderID {
		return nil, domain.ErrNotFound
	}
	return r.order, nil
}

type buyAgainProducts struct {
	domain.ProductRepository
	products []model.Product
}

func (r buyAgainProducts) FindByIDs(context.Context, []model.ID) ([]model.Product, error) {
	return r.products, nil
}

type buyAgainCarts struct {
	cart  model.Cart
	saves int
}

func (r *buyAgainCarts) Get(context.Context, model.ID) (*model.Cart, error) {
	copied := r.cart
	return &copied, nil
}

func (r *buyAgainCarts) Save(_ context.Context, cart *model.Cart) error {
	r.cart = *cart
	r.saves++
	return nil
}

func TestBuyAgainAddsWhatIsLeftAtTodaysPrice(t *testing.T) {
	customer, orderID := model.NewID(), model.NewID()
	plenty := model.Product{ID: model.NewID(), Name: "Mug", PriceSatang: 15000, Stock: 9}
	few := model.Product{ID: model.NewID(), Name: "Lamp", PriceSatang: 40000, Stock: 3}
	soldOut := model.Product{ID: model.NewID(), Name: "Rug", PriceSatang: 90000}
	shirt := model.Product{ID: model.NewID(), Name: "Shirt", PriceSatang: 20000, Stock: 5, Variants: []model.ProductVariant{
		{ID: "m", Name: "M", Stock: 5, Active: true, PriceSatang: 21000},
		{ID: "l", Name: "L", Stock: 5, Active: false, PriceSatang: 21000},
	}}
	gone := model.NewID()
	order := &model.Order{ID: orderID, CustomerID: customer, Items: []model.CartItem{
		{ProductID: plenty.ID, Name: "Mug", Quantity: 2, PriceSatang: 9900},
		{ProductID: few.ID, Name: "Lamp", Quantity: 3},
		{ProductID: soldOut.ID, Name: "Rug", Quantity: 1},
		{ProductID: shirt.ID, VariantID: "m", Name: "Shirt", Quantity: 1},
		{ProductID: shirt.ID, VariantID: "l", Name: "Shirt", Quantity: 1},
		{ProductID: gone, Name: "Clock", Quantity: 1},
	}}
	carts := &buyAgainCarts{cart: model.Cart{UserID: customer, Items: []model.CartItem{
		{ProductID: few.ID, Name: "Lamp", Quantity: 1, PriceSatang: 40000},
	}}}
	uc := &CartUsecase{
		carts: carts, orders: buyAgainOrders{order: order},
		products: buyAgainProducts{products: []model.Product{plenty, few, soldOut, shirt}},
	}

	result, err := uc.BuyAgain(context.Background(), customer, orderID)
	if err != nil {
		t.Fatal(err)
	}
	want := []struct {
		added  int
		reason string
	}{
		{2, ""}, {2, model.BuyAgainFewerLeft}, {0, model.BuyAgainSoldOut},
		{1, ""}, {0, model.BuyAgainUnavailable}, {0, model.BuyAgainUnavailable},
	}
	for i, line := range result.Lines {
		if line.Added != want[i].added || line.Reason != want[i].reason {
			t.Errorf("line %d (%s) = %d %q, want %d %q", i, line.Name, line.Added, line.Reason, want[i].added, want[i].reason)
		}
	}
	if result.Added != 5 || carts.saves != 1 || len(carts.cart.Items) != 3 {
		t.Fatalf("added %d, saves %d, cart %+v", result.Added, carts.saves, carts.cart.Items)
	}
	for _, item := range carts.cart.Items {
		if item.ProductID == plenty.ID && item.PriceSatang != 15000 {
			t.Errorf("mug price = %d, want today's 15000", item.PriceSatang)
		}
		if item.ProductID == few.ID && item.Quantity != 3 {
			t.Errorf("lamps in cart = %d, want 3", item.Quantity)
		}
	}

	if _, err := uc.BuyAgain(context.Background(), model.NewID(), orderID); !errors.Is(err, domain.ErrNotFound) {
		t.Errorf("another customer's order: %v, want not found", err)
	}
}

func TestBuyAgainLeavesTheCartAloneWhenNothingIsLeft(t *testing.T) {
	customer, orderID := model.NewID(), model.NewID()
	order := &model.Order{ID: orderID, CustomerID: customer, Items: []model.CartItem{{ProductID: model.NewID(), Name: "Clock", Quantity: 1}}}
	carts := &buyAgainCarts{cart: model.Cart{UserID: customer}}
	uc := &CartUsecase{carts: carts, orders: buyAgainOrders{order: order}, products: buyAgainProducts{}}
	result, err := uc.BuyAgain(context.Background(), customer, orderID)
	if err != nil || result.Added != 0 || result.Cart == nil || carts.saves != 0 {
		t.Fatalf("result %+v, saves %d, err %v", result, carts.saves, err)
	}
}
