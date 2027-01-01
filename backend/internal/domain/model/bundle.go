package model

import (
	"cmp"
	"slices"
	"strings"
	"time"
)

const (
	BundleMinProducts   = 2
	BundleMaxProducts   = 5
	BundleNameMaxLength = 60
	BundleMaxPercent    = 90
	// BundlesPerShop is how many a shop can offer at a time.
	BundlesPerShop = 20
)

// ProductBundle takes a percentage off one unit of each of its products when
// all of them are bought together from the shop.
type ProductBundle struct {
	ID              ID        `json:"id"`
	SellerID        ID        `json:"seller_id"`
	Name            string    `json:"name"`
	ProductIDs      []ID      `json:"product_ids"`
	DiscountPercent int       `json:"discount_percent"`
	CreatedAt       time.Time `json:"created_at"`
}

// Clean trims the name and keeps a repeated product once; false when the
// bundle cannot be offered like that.
func (b ProductBundle) Clean() (ProductBundle, bool) {
	b.Name = strings.TrimSpace(b.Name)
	b.ProductIDs = distinctIDs(b.ProductIDs)
	return b, detailFits(b.Name, BundleNameMaxLength) &&
		len(b.ProductIDs) >= BundleMinProducts && len(b.ProductIDs) <= BundleMaxProducts &&
		b.DiscountPercent >= 1 && b.DiscountPercent <= BundleMaxPercent
}

// ProductBundleRequest is POST /seller/bundles.
type ProductBundleRequest struct {
	Name            string `json:"name"`
	ProductIDs      []ID   `json:"product_ids"`
	DiscountPercent int    `json:"discount_percent"`
}

// SellerBundle is a bundle with the products that still exist, for its shop.
type SellerBundle struct {
	ProductBundle
	Products []ProductCard `json:"products"`
}

// BundleOffer is a bundle a shopper can buy now.
type BundleOffer struct {
	ID              ID            `json:"id"`
	Name            string        `json:"name"`
	DiscountPercent int           `json:"discount_percent"`
	Products        []ProductCard `json:"products"`
	// The prices are for the cheapest options when HasOptions is true.
	RegularSatang int64 `json:"regular_satang"`
	PriceSatang   int64 `json:"price_satang"`
	HasOptions    bool  `json:"has_options"`
}

// ApplyBundles sets what bundles take off each line and returns the sum. Every
// unit counts for one bundle only, the one with the highest percentage first,
// and the dearest option of a product first. Lines with a flash sale or a
// quantity discount are left out: discounts never add up.
func ApplyBundles(items []CartItem, bundles []ProductBundle) int64 {
	left := make([]int, len(items))
	for i := range items {
		items[i].BundleDiscountSatang = 0
		if items[i].FlashSaleID.IsZero() && items[i].QuantityDiscountPercent == 0 {
			left[i] = items[i].Quantity
		}
	}
	lineOf := func(product ID) int {
		best := -1
		for i := range items {
			if left[i] > 0 && items[i].ProductID == product &&
				(best < 0 || items[i].PriceSatang > items[best].PriceSatang) {
				best = i
			}
		}
		return best
	}
	ordered := slices.SortedFunc(slices.Values(bundles), func(a, b ProductBundle) int {
		return cmp.Or(cmp.Compare(b.DiscountPercent, a.DiscountPercent), cmp.Compare(a.ID.Hex(), b.ID.Hex()))
	})
	var total int64
	for _, bundle := range ordered {
		if len(bundle.ProductIDs) < BundleMinProducts {
			continue
		}
		for complete := true; complete; {
			lines := make([]int, 0, len(bundle.ProductIDs))
			for _, product := range bundle.ProductIDs {
				line := lineOf(product)
				if line < 0 {
					complete = false
					break
				}
				lines = append(lines, line)
			}
			if !complete {
				break
			}
			for _, line := range lines {
				price := items[line].PriceSatang
				off := price - FlashSalePrice(price, bundle.DiscountPercent)
				items[line].BundleDiscountSatang += off
				left[line]--
				total += off
			}
		}
	}
	return total
}
