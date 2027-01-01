package usecase

import (
	"cmp"
	"context"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// CouponWalletUsecase keeps a customer's saved shop vouchers and finds the
// one that saves the most at checkout.
type CouponWalletUsecase struct {
	coupons *CouponUsecase
	wallet  domain.CouponWalletRepository
	now     func() time.Time
}

func NewCouponWalletUsecase(coupons *CouponUsecase, wallet domain.CouponWalletRepository) *CouponWalletUsecase {
	return &CouponWalletUsecase{coupons: coupons, wallet: wallet, now: func() time.Time { return time.Now().UTC() }}
}

// List returns the wallet: what can be used now first, then the rest, each
// group with the voucher that ends first on top.
func (u *CouponWalletUsecase) List(ctx context.Context, userID model.ID) ([]model.WalletVoucher, error) {
	now := u.now()
	coupons, err := u.wallet.List(ctx, userID, now.Add(-model.CouponWalletRetention))
	if err != nil {
		return nil, err
	}
	vouchers := make([]model.WalletVoucher, len(coupons))
	for i := range coupons {
		vouchers[i] = walletVoucher(&coupons[i], now)
	}
	rank := []string{
		model.WalletVoucherReady, model.WalletVoucherUpcoming, model.WalletVoucherUsed,
		model.WalletVoucherGone, model.WalletVoucherExpired,
	}
	slices.SortStableFunc(vouchers, func(a, b model.WalletVoucher) int {
		return cmp.Or(
			cmp.Compare(slices.Index(rank, a.State), slices.Index(rank, b.State)), a.EndsAt.Compare(b.EndsAt),
		)
	})
	return vouchers, nil
}

// Save keeps a voucher that is public on a shop's page.
func (u *CouponWalletUsecase) Save(ctx context.Context, userID, couponID model.ID) error {
	coupon, err := u.coupons.coupons.FindByID(ctx, couponID)
	if err != nil {
		return err
	}
	now := u.now()
	if coupon == nil || coupon.OwnerType != model.CouponOwnerSeller ||
		coupon.Visibility != model.CouponVisibilityPublic || !couponIsUsable(coupon) || !now.Before(coupon.EndsAt) {
		return domain.ErrNotFound
	}
	others, err := u.wallet.CountOthers(ctx, userID, couponID)
	if err != nil {
		return err
	}
	if others >= model.CouponWalletLimit {
		return domain.ErrVoucherWalletFull
	}
	return u.wallet.Save(ctx, userID, coupon, now)
}

// Remove takes a saved voucher out. A reward for following a shop stays.
func (u *CouponWalletUsecase) Remove(ctx context.Context, userID, couponID model.ID) error {
	return u.wallet.Remove(ctx, userID, couponID)
}

// Suggest returns the voucher in the wallet that takes the most off the
// products, or nil when none fits. Of two equal ones it is the one that ends
// first. Applying it still goes through the quote and its checks.
func (u *CouponWalletUsecase) Suggest(
	ctx context.Context, userID model.ID, requests []model.CouponQuoteLineRequest,
) (*model.VoucherSuggestion, error) {
	lines, _, err := u.coupons.serverPricedCouponLines(ctx, requests)
	if err != nil {
		return nil, err
	}
	now := u.now()
	coupons, err := u.wallet.List(ctx, userID, now)
	if err != nil {
		return nil, err
	}
	var best *model.VoucherSuggestion
	for i := range coupons {
		coupon := &coupons[i].Coupon
		voucher := walletVoucher(&coupons[i], now)
		eligible := eligibleCouponSubtotal(coupon, lines)
		if voucher.State != model.WalletVoucherReady || eligible <= 0 || eligible < coupon.MinSpendSatang {
			continue
		}
		discount, err := couponDiscount(coupon, eligible, couponLinesTotal(lines))
		if err != nil {
			continue // Its budget is too low for this checkout.
		}
		if best == nil || discount > best.DiscountSatang ||
			(discount == best.DiscountSatang && voucher.EndsAt.Before(best.Voucher.EndsAt)) {
			best = &model.VoucherSuggestion{Voucher: voucher, DiscountSatang: discount}
		}
	}
	return best, nil
}

func walletVoucher(item *model.WalletCoupon, now time.Time) model.WalletVoucher {
	coupon := &item.Coupon
	voucher := model.WalletVoucher{
		ShopVoucher: model.PublicShopVoucher(coupon), ShopName: item.ShopName, Reward: item.Reward,
	}
	if coupon.OwnerID != nil {
		voucher.SellerID = *coupon.OwnerID
	}
	switch {
	case !now.Before(coupon.EndsAt):
		voucher.State = model.WalletVoucherExpired
	case item.Uses >= couponUsesPerUser(coupon):
		voucher.State = model.WalletVoucherUsed
	case couponIsUsable(coupon) && now.Before(coupon.StartsAt):
		voucher.State = model.WalletVoucherUpcoming
	case !couponIsRunning(coupon, now), coupon.Visibility == model.CouponVisibilityFollowers && !item.Reward,
		coupon.BudgetSatang > 0 && coupon.RedeemedBudgetSatang+coupon.ReservedBudgetSatang >= coupon.BudgetSatang:
		voucher.State = model.WalletVoucherGone
	default:
		voucher.State = model.WalletVoucherReady
	}
	return voucher
}
