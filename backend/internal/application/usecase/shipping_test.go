package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type shippingRatesFake struct {
	rates map[model.ID]model.ShippingRate
	err   error
}

func (f shippingRatesFake) ShippingRates(_ context.Context, ids []model.ID) (map[model.ID]model.ShippingRate, error) {
	if f.err != nil {
		return nil, f.err
	}
	result := map[model.ID]model.ShippingRate{}
	for _, id := range ids {
		if rate, ok := f.rates[id]; ok {
			result[id] = rate
		}
	}
	return result, nil
}

func TestShippingRateFeeFor(t *testing.T) {
	rate := model.ShippingRate{FeeSatang: 4000, FreeShippingMinSatang: 50000}
	for subtotal, want := range map[int64]int64{10000: 4000, 49999: 4000, 50000: 0, 90000: 0} {
		if got := rate.FeeFor(subtotal); got != want {
			t.Fatalf("FeeFor(%d) = %d, want %d", subtotal, got, want)
		}
	}
	if got := (model.ShippingRate{FeeSatang: 3000}).FeeFor(1_000_000); got != 3000 {
		t.Fatalf("without a threshold the fee always applies, got %d", got)
	}
	if got := (model.ShippingRate{}).FeeFor(100); got != 0 {
		t.Fatalf("shops without a fee ship free, got %d", got)
	}
}

// twoShopCheckout has one line from a shop charging 40 baht (free from 500
// baht) and one from a shop that set no fee.
type twoShopCheckout struct {
	userID, paidShop, freeShop model.ID
	lamp, mug                  *model.Product
	orders                     *checkoutOrderRepo
	checkouts                  *checkoutReceiptRepo
	uc                         *CartUsecase
}

func newTwoShopCheckout(t *testing.T, lampQuantity int) *twoShopCheckout {
	t.Helper()
	f := &twoShopCheckout{userID: model.NewID(), paidShop: model.NewID(), freeShop: model.NewID()}
	f.lamp = &model.Product{ID: model.NewID(), SellerID: f.paidShop, SellerName: "Lamp shop", Name: "Lamp", Price: 150, PriceSatang: 15000, Stock: 10}
	f.mug = &model.Product{ID: model.NewID(), SellerID: f.freeShop, SellerName: "Mug shop", Name: "Mug", Price: 90, PriceSatang: 9000, Stock: 10}
	products := &checkoutProductRepo{products: map[model.ID]*model.Product{f.lamp.ID: f.lamp, f.mug.ID: f.mug}}
	carts := &checkoutCartRepo{cart: &model.Cart{
		ID: model.NewID(), UserID: f.userID,
		Items: []model.CartItem{{ProductID: f.lamp.ID, Quantity: lampQuantity}, {ProductID: f.mug.ID, Quantity: 1}},
	}}
	f.orders = &checkoutOrderRepo{}
	f.checkouts = &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{}}
	f.uc = NewCartUsecase(
		carts, products,
		&checkoutUserRepo{user: &model.User{ID: f.userID, Name: "Ada", Address: "Bangkok"}},
		f.orders, f.checkouts, &stockReservationFake{}, 15*time.Minute, checkoutTx{}, nil,
	).WithShippingRates(shippingRatesFake{rates: map[model.ID]model.ShippingRate{
		f.paidShop: {FeeSatang: 4000, FreeShippingMinSatang: 50000},
	}})
	return f
}

func (f *twoShopCheckout) order(t *testing.T, sellerID model.ID) model.Order {
	t.Helper()
	for _, order := range f.orders.orders {
		if order.SellerID == sellerID {
			return order
		}
	}
	t.Fatalf("no order for seller %s", sellerID.Hex())
	return model.Order{}
}

func TestCheckoutChargesEachShopsShippingFee(t *testing.T) {
	f := newTwoShopCheckout(t, 2)
	if _, _, err := f.uc.Checkout(context.Background(), f.userID, nil, "shipping-checkout-0001", ""); err != nil {
		t.Fatalf("checkout: %v", err)
	}
	lampOrder := f.order(t, f.paidShop)
	if lampOrder.ShippingCostSatang != 4000 || lampOrder.SubtotalSatang != 30000 ||
		lampOrder.TotalSatang != 34000 || lampOrder.Total != 340 {
		t.Fatalf("the lamp order should carry the 40 baht fee: %+v", lampOrder)
	}
	mugOrder := f.order(t, f.freeShop)
	if mugOrder.ShippingCostSatang != 0 || mugOrder.TotalSatang != 9000 {
		t.Fatalf("a shop without a fee ships free: %+v", mugOrder)
	}
	if got := f.checkouts.items["shipping-checkout-0001"].TotalSatang; got != 43000 {
		t.Fatalf("the payment amount must include shipping, got %d", got)
	}
}

func TestCheckoutShipsFreeFromTheShopsThreshold(t *testing.T) {
	f := newTwoShopCheckout(t, 4) // 600 baht of lamps
	if _, _, err := f.uc.Checkout(context.Background(), f.userID, nil, "shipping-checkout-0002", ""); err != nil {
		t.Fatalf("checkout: %v", err)
	}
	if lampOrder := f.order(t, f.paidShop); lampOrder.ShippingCostSatang != 0 || lampOrder.TotalSatang != 60000 {
		t.Fatalf("orders over the threshold ship free: %+v", lampOrder)
	}
}

func TestCheckoutFailsWhenShippingRatesCannotBeRead(t *testing.T) {
	f := newTwoShopCheckout(t, 1)
	f.uc.WithShippingRates(shippingRatesFake{err: errors.New("profiles unavailable")})
	if _, _, err := f.uc.Checkout(context.Background(), f.userID, nil, "shipping-checkout-0003", ""); err == nil {
		t.Fatal("checkout must not guess a shipping fee")
	}
	if len(f.orders.orders) != 0 {
		t.Fatal("no order should be created without a shipping fee")
	}
}

func TestQuoteShippingGroupsLinesByShop(t *testing.T) {
	f := newTwoShopCheckout(t, 1)
	quote, err := f.uc.QuoteShipping(context.Background(), []model.CouponQuoteLineRequest{
		{ProductID: f.lamp.ID.Hex(), Quantity: 2},
		{ProductID: f.mug.ID.Hex(), Quantity: 1},
		{ProductID: f.lamp.ID.Hex(), Quantity: 1},
	})
	if err != nil {
		t.Fatalf("quote: %v", err)
	}
	if quote.ShippingSatang != 4000 || len(quote.Sellers) != 2 {
		t.Fatalf("unexpected quote: %+v", quote)
	}
	lamp := quote.Sellers[0]
	if lamp.SellerID != f.paidShop || lamp.SubtotalSatang != 45000 || lamp.ShippingSatang != 4000 ||
		lamp.FreeShippingMinSatang != 50000 || lamp.SellerName != "Lamp shop" {
		t.Fatalf("unexpected lamp shop quote: %+v", lamp)
	}
	if quote.Sellers[1].ShippingSatang != 0 {
		t.Fatalf("the mug shop ships free: %+v", quote.Sellers[1])
	}

	for name, lines := range map[string][]model.CouponQuoteLineRequest{
		"empty":        nil,
		"bad id":       {{ProductID: "nope", Quantity: 1}},
		"zero":         {{ProductID: f.lamp.ID.Hex(), Quantity: 0}},
		"missing item": {{ProductID: model.NewID().Hex(), Quantity: 1}},
	} {
		if _, err := f.uc.QuoteShipping(context.Background(), lines); err == nil {
			t.Fatalf("%s lines should be refused", name)
		}
	}
	if _, err := f.uc.QuoteShipping(context.Background(), nil); !errors.Is(err, domain.ErrNoItemsSelected) {
		t.Fatalf("expected ErrNoItemsSelected, got %v", err)
	}
}

func TestSellerProfileShippingRateBounds(t *testing.T) {
	for name, req := range map[string]model.SellerProfileRequest{
		"negative fee":       {ShippingFeeSatang: -1},
		"fee too high":       {ShippingFeeSatang: model.MaxShippingFeeSatang + 1},
		"negative threshold": {FreeShippingMinSatang: -1},
	} {
		if _, err := canonicalSellerProfileRequest(req); !errors.Is(err, domain.ErrInvalidSellerProfile) {
			t.Fatalf("%s: expected ErrInvalidSellerProfile, got %v", name, err)
		}
	}
	if _, err := canonicalSellerProfileRequest(model.SellerProfileRequest{
		ShippingFeeSatang: 4000, FreeShippingMinSatang: 50000,
	}); err != nil {
		t.Fatalf("a normal rate should be accepted: %v", err)
	}
}

func TestCheckoutRefusesAShopOnHoliday(t *testing.T) {
	f := newTwoShopCheckout(t, 1)
	f.uc.WithShippingRates(shippingRatesFake{rates: map[model.ID]model.ShippingRate{
		f.freeShop: {HolidayUntil: "2999-01-01"},
	}})
	if _, _, err := f.uc.Checkout(context.Background(), f.userID, nil, "holiday-checkout-001", ""); !errors.Is(err, domain.ErrShopOnHoliday) {
		t.Fatalf("checkout with a closed shop = %v, want ErrShopOnHoliday", err)
	}
	quote, err := f.uc.QuoteShipping(context.Background(), []model.CouponQuoteLineRequest{{ProductID: f.mug.ID.Hex(), Quantity: 1}})
	if err != nil || quote.Sellers[0].HolidayUntil != "2999-01-01" {
		t.Fatalf("the quote must name the return date: %+v, %v", quote, err)
	}
}

func TestCheckoutKeepsThePromisedDeliveryDays(t *testing.T) {
	f := newTwoShopCheckout(t, 1)
	f.uc.WithShippingRates(shippingRatesFake{rates: map[model.ID]model.ShippingRate{
		f.paidShop: {Delivery: model.DeliveryTimes{PackingDays: 1, MinDays: 1, MaxDays: 3}},
	}})
	now := time.Now()
	quote, err := f.uc.QuoteShipping(context.Background(), []model.CouponQuoteLineRequest{{ProductID: f.lamp.ID.Hex(), Quantity: 1}})
	if err != nil {
		t.Fatal(err)
	}
	from, until := model.BangkokDay(now.AddDate(0, 0, 2)), model.BangkokDay(now.AddDate(0, 0, 4))
	if got := quote.Sellers[0]; got.EstimatedDeliveryFrom != from || got.EstimatedDeliveryUntil != until {
		t.Fatalf("quote = %+v, want %s to %s", got, from, until)
	}
	if _, _, err := f.uc.Checkout(context.Background(), f.userID, nil, "delivery-days-0001", ""); err != nil {
		t.Fatal(err)
	}
	for _, order := range f.orders.orders {
		wantFrom, wantUntil := "", ""
		if order.SellerID == f.paidShop {
			wantFrom, wantUntil = from, until
		}
		if order.EstimatedDeliveryFrom != wantFrom || order.EstimatedDeliveryUntil != wantUntil {
			t.Errorf("order of %s promises %q to %q", order.SellerName, order.EstimatedDeliveryFrom, order.EstimatedDeliveryUntil)
		}
	}
}
