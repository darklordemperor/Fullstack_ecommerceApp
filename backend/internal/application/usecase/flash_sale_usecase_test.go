package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestFlashSalePriceRoundsHalfUp(t *testing.T) {
	for _, test := range []struct {
		regular int64
		percent int
		want    int64
	}{
		{100000, 20, 80000},
		{999, 15, 849},   // 849.15 rounds down
		{1999, 25, 1499}, // 1499.25
		{150, 50, 75},
		{1, 90, 0}, // 0.1 satang rounds to 0
	} {
		if got := model.FlashSalePrice(test.regular, test.percent); got != test.want {
			t.Errorf("FlashSalePrice(%d, %d) = %d, want %d", test.regular, test.percent, got, test.want)
		}
	}
}

func TestFlashSaleStatus(t *testing.T) {
	now := time.Date(2026, 12, 6, 12, 0, 0, 0, time.UTC)
	cancelled := now.Add(-time.Minute)
	sale := model.FlashSale{StartsAt: now.Add(-time.Hour), EndsAt: now.Add(time.Hour), RemainingUnits: 3}
	cases := map[string]model.FlashSale{
		model.FlashSaleStatusActive:    sale,
		model.FlashSaleStatusScheduled: {StartsAt: now.Add(time.Hour), EndsAt: now.Add(2 * time.Hour), RemainingUnits: 3},
		model.FlashSaleStatusEnded:     {StartsAt: now.Add(-2 * time.Hour), EndsAt: now, RemainingUnits: 3},
		model.FlashSaleStatusSoldOut:   {StartsAt: sale.StartsAt, EndsAt: sale.EndsAt},
		model.FlashSaleStatusCancelled: {StartsAt: sale.StartsAt, EndsAt: sale.EndsAt, RemainingUnits: 3, CancelledAt: &cancelled},
	}
	for want, sale := range cases {
		if got := sale.StatusAt(now); got != want {
			t.Errorf("status = %s, want %s", got, want)
		}
	}
}

func TestValidFlashSale(t *testing.T) {
	now := time.Date(2026, 12, 6, 12, 0, 0, 0, time.UTC)
	valid := model.FlashSaleRequest{
		DiscountPercent: 20, QuantityLimit: 10, PerCustomerLimit: 2,
		StartsAt: now, EndsAt: now.Add(time.Hour),
	}
	if !validFlashSale(valid, now) {
		t.Fatal("a 20% one-hour sale starting now should be valid")
	}
	for name, change := range map[string]func(*model.FlashSaleRequest){
		"discount too small":      func(r *model.FlashSaleRequest) { r.DiscountPercent = 4 },
		"discount too large":      func(r *model.FlashSaleRequest) { r.DiscountPercent = 91 },
		"no units":                func(r *model.FlashSaleRequest) { r.QuantityLimit = 0 },
		"too many units":          func(r *model.FlashSaleRequest) { r.QuantityLimit = model.FlashSaleMaxUnits + 1 },
		"per customer over 10":    func(r *model.FlashSaleRequest) { r.PerCustomerLimit = 11 },
		"per customer over units": func(r *model.FlashSaleRequest) { r.QuantityLimit, r.PerCustomerLimit = 1, 2 },
		"started long ago":        func(r *model.FlashSaleRequest) { r.StartsAt = now.Add(-time.Hour) },
		"starts too late": func(r *model.FlashSaleRequest) {
			r.StartsAt, r.EndsAt = now.Add(31*24*time.Hour), now.Add(32*24*time.Hour)
		},
		"too short":         func(r *model.FlashSaleRequest) { r.EndsAt = now.Add(10 * time.Minute) },
		"too long":          func(r *model.FlashSaleRequest) { r.EndsAt = now.Add(8 * 24 * time.Hour) },
		"ends before start": func(r *model.FlashSaleRequest) { r.EndsAt = now.Add(-time.Minute) },
	} {
		request := valid
		change(&request)
		if validFlashSale(request, now) {
			t.Errorf("%s: should be invalid", name)
		}
	}
	slowClock := valid
	slowClock.StartsAt = now.Add(-2 * time.Minute)
	if !validFlashSale(slowClock, now) {
		t.Error("a start a moment ago means now")
	}
}

type flashSaleRepoStub struct {
	domain.FlashSaleRepository
	created []model.FlashSale
	overlap bool
	active  map[model.ID]model.FlashSale
}

func (s *flashSaleRepoStub) HasOverlap(context.Context, model.ID, time.Time, time.Time) (bool, error) {
	return s.overlap, nil
}

func (s *flashSaleRepoStub) Create(_ context.Context, sale *model.FlashSale) error {
	sale.ID = model.NewID()
	s.created = append(s.created, *sale)
	return nil
}

func (s *flashSaleRepoStub) ActiveForProducts(context.Context, []model.ID, time.Time) (map[model.ID]model.FlashSale, error) {
	return s.active, nil
}

type flashSaleProductsStub struct{ product *model.Product }

func (s flashSaleProductsStub) FindByID(context.Context, model.ID) (*model.Product, error) {
	return s.product, nil
}

func (s flashSaleProductsStub) FindByIDs(context.Context, []model.ID) ([]model.Product, error) {
	return []model.Product{*s.product}, nil
}

func TestCreateFlashSale(t *testing.T) {
	now := time.Date(2026, 12, 6, 12, 0, 0, 0, time.UTC)
	seller := model.NewID()
	product := &model.Product{ID: model.NewID(), SellerID: seller, Name: "Kettle", PriceSatang: 100000}
	request := model.FlashSaleRequest{
		ProductID: product.ID.Hex(), DiscountPercent: 20, QuantityLimit: 5, PerCustomerLimit: 2,
		StartsAt: now.Add(-time.Minute), EndsAt: now.Add(time.Hour),
	}
	newUsecase := func(repo *flashSaleRepoStub) *FlashSaleUsecase {
		uc := NewFlashSaleUsecase(repo, flashSaleProductsStub{product: product})
		uc.now = func() time.Time { return now }
		return uc
	}

	repo := &flashSaleRepoStub{}
	view, err := newUsecase(repo).Create(context.Background(), seller, request)
	if err != nil {
		t.Fatal(err)
	}
	if view.Status != model.FlashSaleStatusActive || view.RemainingUnits != 5 || !view.StartsAt.Equal(now) ||
		view.ProductName != "Kettle" {
		t.Fatalf("created %+v", view)
	}

	if _, err := newUsecase(&flashSaleRepoStub{}).Create(context.Background(), model.NewID(), request); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("another seller's product: err = %v", err)
	}
	if _, err := newUsecase(&flashSaleRepoStub{overlap: true}).Create(context.Background(), seller, request); !errors.Is(err, domain.ErrFlashSaleOverlap) {
		t.Fatalf("overlap: err = %v", err)
	}
	request.DiscountPercent = 95
	if _, err := newUsecase(&flashSaleRepoStub{}).Create(context.Background(), seller, request); !errors.Is(err, domain.ErrInvalidFlashSale) {
		t.Fatalf("invalid: err = %v", err)
	}
}

type productRepoStub struct {
	domain.ProductRepository
	product model.Product
}

func (s productRepoStub) FindByID(context.Context, model.ID) (*model.Product, error) {
	product := s.product
	return &product, nil
}

func TestFlashSaleProductsPriceVariantsAndCartLines(t *testing.T) {
	product := model.Product{
		ID: model.NewID(), PriceSatang: 50000,
		Variants: []model.ProductVariant{{ID: "m", Name: "Size M", PriceSatang: 60000, Active: true, Stock: 5}},
	}
	sale := model.FlashSale{ID: model.NewID(), ProductID: product.ID, DiscountPercent: 25, RemainingUnits: 4, PerCustomerLimit: 2}
	priced := NewFlashSaleProducts(productRepoStub{product: product},
		&flashSaleRepoStub{active: map[model.ID]model.FlashSale{product.ID: sale}})

	loaded, err := priced.FindByID(context.Background(), product.ID)
	if err != nil {
		t.Fatal(err)
	}
	if loaded.FlashSale == nil || loaded.FlashSale.SalePriceSatang != 37500 || loaded.FlashSale.PerCustomerLimit != 2 {
		t.Fatalf("offer = %+v", loaded.FlashSale)
	}
	line, err := cartItemFromProduct(loaded, "m", 2)
	if err != nil {
		t.Fatal(err)
	}
	if line.PriceSatang != 45000 || line.RegularPriceSatang != 60000 || line.FlashSaleID != sale.ID {
		t.Fatalf("variant line = %+v", line)
	}

	regular, err := cartItemFromProduct(&product, "m", 1)
	if err != nil {
		t.Fatal(err)
	}
	if regular.PriceSatang != 60000 || !regular.FlashSaleID.IsZero() || regular.RegularPriceSatang != 0 {
		t.Fatalf("line without a sale = %+v", regular)
	}
}

type flashSaleClaimerStub struct {
	claimed bool
	got     model.FlashSaleClaim
	limit   int
}

func (s *flashSaleClaimerStub) Claim(_ context.Context, claim model.FlashSaleClaim, perCustomer int, _ time.Time) (bool, error) {
	s.got, s.limit = claim, perCustomer
	return s.claimed, nil
}

func TestCheckoutClaimsFlashSaleUnits(t *testing.T) {
	user, checkout := model.NewID(), model.NewID()
	product := &model.Product{FlashSale: &model.ProductFlashSale{ID: model.NewID(), PerCustomerLimit: 2}}
	item := model.CartItem{FlashSaleID: product.FlashSale.ID, Quantity: 2}

	claimer := &flashSaleClaimerStub{claimed: true}
	uc := (&CartUsecase{}).WithFlashSales(claimer)
	if err := uc.claimFlashSale(context.Background(), user, checkout, product, item); err != nil {
		t.Fatal(err)
	}
	if claimer.got.SaleID != item.FlashSaleID || claimer.got.UserID != user || claimer.got.CheckoutID != checkout ||
		claimer.got.Quantity != 2 || claimer.limit != 2 {
		t.Fatalf("claim = %+v limit %d", claimer.got, claimer.limit)
	}

	refused := (&CartUsecase{}).WithFlashSales(&flashSaleClaimerStub{})
	if err := refused.claimFlashSale(context.Background(), user, checkout, product, item); !errors.Is(err, domain.ErrFlashSaleLimit) {
		t.Fatalf("refused claim: err = %v", err)
	}
	if err := refused.claimFlashSale(context.Background(), user, checkout, &model.Product{}, model.CartItem{Quantity: 1}); err != nil {
		t.Fatalf("a regular line claims nothing: %v", err)
	}
}
