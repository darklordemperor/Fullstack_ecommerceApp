package model

import "time"

// CouponWalletLimit is how many vouchers a customer can save.
const CouponWalletLimit = 50

// CouponWalletRetention keeps an ended voucher in the wallet for a while, so
// that it does not vanish without a word.
const CouponWalletRetention = 30 * 24 * time.Hour

// States of a voucher in a customer's wallet.
const (
	WalletVoucherReady    = "ready"
	WalletVoucherUpcoming = "upcoming"
	WalletVoucherUsed     = "used"
	// WalletVoucherGone was withdrawn by the shop or is used up by others.
	WalletVoucherGone    = "gone"
	WalletVoucherExpired = "expired"
)

// SavedVoucher is a shop voucher a customer keeps for a later order.
type SavedVoucher struct {
	CouponID  ID        `json:"coupon_id"`
	Code      string    `json:"code"`
	CreatedAt time.Time `json:"created_at"`
}

// PublicShopVoucher is what shoppers may know about a coupon.
func PublicShopVoucher(coupon *Coupon) ShopVoucher {
	return ShopVoucher{
		ID: coupon.ID, Code: coupon.Code, Description: coupon.Description, CouponType: coupon.CouponType,
		DiscountType: coupon.DiscountType, DiscountValue: coupon.DiscountValue,
		MaxDiscountSatang: coupon.MaxDiscountSatang, MinSpendSatang: coupon.MinSpendSatang,
		StartsAt: coupon.StartsAt, EndsAt: coupon.EndsAt,
	}
}

// WalletCoupon is a coupon in a customer's wallet as stored.
type WalletCoupon struct {
	Coupon   Coupon
	ShopName string
	// Reward came with following the shop; it cannot be taken out.
	Reward bool
	// Uses counts the customer's orders with it, unpaid ones included.
	Uses int64
}

// WalletVoucher is what a customer sees of a voucher in their wallet.
type WalletVoucher struct {
	ShopVoucher
	SellerID ID     `json:"seller_id"`
	ShopName string `json:"shop_name"`
	Reward   bool   `json:"reward"`
	State    string `json:"state"`
}

// VoucherSuggestion is the saved voucher that takes the most off a checkout.
type VoucherSuggestion struct {
	Voucher        WalletVoucher `json:"voucher"`
	DiscountSatang int64         `json:"discount_satang"`
}
