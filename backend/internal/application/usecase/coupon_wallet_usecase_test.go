package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type couponWalletFake struct {
	items  []model.WalletCoupon
	others int64
	saved  []model.ID
}

func (f *couponWalletFake) CountOthers(context.Context, model.ID, model.ID) (int64, error) {
	return f.others, nil
}

func (f *couponWalletFake) Save(_ context.Context, _ model.ID, coupon *model.Coupon, _ time.Time) error {
	f.saved = append(f.saved, coupon.ID)
	return nil
}

func (f *couponWalletFake) Remove(context.Context, model.ID, model.ID) error { return nil }

func (f *couponWalletFake) List(context.Context, model.ID, time.Time) ([]model.WalletCoupon, error) {
	return f.items, nil
}

func walletCoupon(seller model.ID, code string, change func(*model.WalletCoupon)) model.WalletCoupon {
	item := model.WalletCoupon{ShopName: "Mug shop", Coupon: model.Coupon{
		ID: model.NewID(), Code: code, OwnerType: model.CouponOwnerSeller, OwnerID: &seller,
		Visibility: model.CouponVisibilityPublic, Active: true, Status: model.CouponStatusActive,
		DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
		StartsAt: time.Now().Add(-time.Hour), EndsAt: time.Now().Add(48 * time.Hour),
	}}
	if change != nil {
		change(&item)
	}
	return item
}

func TestWalletSuggestsTheVoucherThatSavesTheMost(t *testing.T) {
	seller, product := model.NewID(), model.NewID()
	wallet := &couponWalletFake{items: []model.WalletCoupon{
		walletCoupon(seller, "TEN", nil),
		walletCoupon(seller, "USED", func(i *model.WalletCoupon) { i.Coupon.DiscountValue, i.Uses = 90, 1 }),
		walletCoupon(seller, "BIGCART", func(i *model.WalletCoupon) {
			i.Coupon.DiscountValue, i.Coupon.MinSpendSatang = 50, 100_000
		}),
		walletCoupon(model.NewID(), "OTHERSHOP", func(i *model.WalletCoupon) { i.Coupon.DiscountValue = 80 }),
		walletCoupon(seller, "TWENTYLATE", func(i *model.WalletCoupon) {
			i.Coupon.DiscountValue, i.Coupon.EndsAt = 20, time.Now().Add(72*time.Hour)
		}),
		walletCoupon(seller, "TWENTYSOON", func(i *model.WalletCoupon) {
			i.Coupon.DiscountValue, i.Coupon.EndsAt = 20, time.Now().Add(time.Hour)
		}),
	}}
	uc := NewCouponWalletUsecase(NewCouponUsecase(&couponFake{}, &checkoutProductRepo{products: map[model.ID]*model.Product{
		product: {ID: product, SellerID: seller, Name: "Mug", PriceSatang: 50_000, Stock: 5},
	}}), wallet)
	lines := []model.CouponQuoteLineRequest{{ProductID: product.Hex(), Quantity: 1}}
	best, err := uc.Suggest(context.Background(), model.NewID(), lines)
	if err != nil || best == nil || best.Voucher.Code != "TWENTYSOON" || best.DiscountSatang != 10_000 {
		t.Fatalf("best = %+v, err %v", best, err)
	}
	wallet.items = wallet.items[1:4]
	if best, err := uc.Suggest(context.Background(), model.NewID(), lines); err != nil || best != nil {
		t.Fatalf("nothing fits, got %+v, err %v", best, err)
	}
}

func TestWalletSaysWhatEachVoucherIsGoodFor(t *testing.T) {
	seller := model.NewID()
	followers := func(i *model.WalletCoupon) { i.Coupon.Visibility = model.CouponVisibilityFollowers }
	uc := NewCouponWalletUsecase(NewCouponUsecase(&couponFake{}), &couponWalletFake{items: []model.WalletCoupon{
		walletCoupon(seller, "EXPIRED", func(i *model.WalletCoupon) { i.Coupon.EndsAt = time.Now().Add(-time.Hour) }),
		walletCoupon(seller, "WITHDRAWN", func(i *model.WalletCoupon) { i.Coupon.Active = false }),
		walletCoupon(seller, "NOTMINE", followers),
		walletCoupon(seller, "USED", func(i *model.WalletCoupon) { i.Uses = 1 }),
		walletCoupon(seller, "TOMORROW", func(i *model.WalletCoupon) { i.Coupon.StartsAt = time.Now().Add(24 * time.Hour) }),
		walletCoupon(seller, "LATER", nil),
		walletCoupon(seller, "REWARD", func(i *model.WalletCoupon) {
			followers(i)
			i.Reward, i.Coupon.EndsAt = true, time.Now().Add(time.Hour)
		}),
	}})
	vouchers, err := uc.List(context.Background(), model.NewID())
	if err != nil {
		t.Fatal(err)
	}
	want := []struct{ code, state string }{
		{"REWARD", model.WalletVoucherReady}, {"LATER", model.WalletVoucherReady},
		{"TOMORROW", model.WalletVoucherUpcoming}, {"USED", model.WalletVoucherUsed},
		{"WITHDRAWN", model.WalletVoucherGone}, {"NOTMINE", model.WalletVoucherGone},
		{"EXPIRED", model.WalletVoucherExpired},
	}
	for i, expected := range want {
		if vouchers[i].Code != expected.code || vouchers[i].State != expected.state {
			t.Errorf("%d: %s is %s, want %+v", i, vouchers[i].Code, vouchers[i].State, expected)
		}
	}
}

func TestOnlyPublicShopVouchersCanBeSaved(t *testing.T) {
	seller := model.NewID()
	for _, tt := range []struct {
		name   string
		change func(*model.WalletCoupon)
		others int64
		want   error
	}{
		{"public", nil, model.CouponWalletLimit - 1, nil},
		{"wallet full", nil, model.CouponWalletLimit, domain.ErrVoucherWalletFull},
		{"for followers", func(i *model.WalletCoupon) { i.Coupon.Visibility = model.CouponVisibilityFollowers }, 0, domain.ErrNotFound},
		{"of the platform", func(i *model.WalletCoupon) { i.Coupon.OwnerType = model.CouponOwnerPlatform }, 0, domain.ErrNotFound},
		{"ended", func(i *model.WalletCoupon) { i.Coupon.EndsAt = time.Now().Add(-time.Minute) }, 0, domain.ErrNotFound},
	} {
		coupon := walletCoupon(seller, "CODE", tt.change).Coupon
		wallet := &couponWalletFake{others: tt.others}
		err := NewCouponWalletUsecase(NewCouponUsecase(&couponFake{coupon: &coupon}), wallet).
			Save(context.Background(), model.NewID(), coupon.ID)
		if !errors.Is(err, tt.want) || (len(wallet.saved) == 1) != (tt.want == nil) {
			t.Errorf("%s: err %v, saved %v", tt.name, err, wallet.saved)
		}
	}
}
