package usecase

import (
	"crypto/sha256"
	"encoding/hex"
	"sort"
	"strconv"
	"strings"

	"ecommerce/backend/internal/domain/model"
)

func checkoutFingerprint(selected map[string]bool, couponCode string) string {
	return checkoutStackFingerprint(
		selected,
		model.CouponSelection{LegacyCode: couponCode},
	)
}

func checkoutStackFingerprint(
	selected map[string]bool,
	selection model.CouponSelection,
) string {
	selection, _ = canonicalCouponSelection(selection)
	coupons := couponSelectionFingerprint(selection)
	if selected == nil {
		return hashFingerprint("cart:all:" + coupons)
	}
	ids := make([]string, 0, len(selected))
	for line := range selected {
		ids = append(ids, line)
	}
	sort.Strings(ids)
	return hashFingerprint("cart:" + strings.Join(ids, ",") + ":" + coupons)
}

func buyNowStackFingerprint(
	productID model.ID,
	variantID string,
	quantity int,
	selection model.CouponSelection,
) string {
	selection, _ = canonicalCouponSelection(selection)
	return hashFingerprint(
		"buy-now:" + productID.Hex() + ":" + variantID + ":" +
			strconv.Itoa(quantity) + ":" +
			couponSelectionFingerprint(selection),
	)
}

func couponSelectionFingerprint(selection model.CouponSelection) string {
	return "legacy:" + selection.LegacyCode +
		":seller:" + selection.SellerCode +
		":platform:" + selection.PlatformCode
}

// withAddressFingerprint adds an explicitly chosen delivery address to a
// checkout fingerprint, so reusing an idempotency key with a different address
// is a conflict instead of a replay. Requests that use the default address
// keep their earlier fingerprint, so receipts stored before address selection
// existed still replay.
func withAddressFingerprint(fingerprint string, addressID model.ID) string {
	if addressID.IsZero() {
		return fingerprint
	}
	return hashFingerprint(fingerprint + ":address:" + addressID.Hex())
}

func hashFingerprint(value string) string {
	sum := sha256.Sum256([]byte(value))
	return hex.EncodeToString(sum[:])
}

// withPointsFingerprint adds the points a checkout spends; without any the
// fingerprint stays what it was before points existed.
func withPointsFingerprint(fingerprint string, points int) string {
	if points == 0 {
		return fingerprint
	}
	return hashFingerprint(fingerprint + ":points:" + strconv.Itoa(points))
}
