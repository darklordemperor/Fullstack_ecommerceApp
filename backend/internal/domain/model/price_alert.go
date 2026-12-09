package model

import (
	"fmt"
	"strconv"
	"strings"
)

// Wishlist deal notifications go to every customer who wishlisted the
// product; their push is controlled by the wishlist_deals preference.
const (
	NotificationTypePriceDrop         = "price_drop"
	NotificationTypeWishlistFlashSale = "wishlist_flash_sale"
)

// PriceDropMinPercent is the smallest regular price cut that notifies
// wishlisters, so tiny changes do not.
const PriceDropMinPercent = 5

// IsPriceDrop reports a cut of at least PriceDropMinPercent from before to
// after (both in satang).
func IsPriceDrop(before, after int64) bool {
	return before > 0 && after > 0 && after < before &&
		after*100 <= before*(100-PriceDropMinPercent)
}

// FormatBaht formats satang as ฿1,234.50.
func FormatBaht(satang int64) string {
	sign := ""
	if satang < 0 {
		sign, satang = "-", -satang
	}
	whole := strconv.FormatInt(satang/100, 10)
	var grouped strings.Builder
	for i, digit := range whole {
		if i > 0 && (len(whole)-i)%3 == 0 {
			grouped.WriteByte(',')
		}
		grouped.WriteRune(digit)
	}
	return fmt.Sprintf("%s฿%s.%02d", sign, grouped.String(), satang%100)
}
