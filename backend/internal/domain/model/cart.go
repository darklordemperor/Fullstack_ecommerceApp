package model

import (
	"time"
)

type Cart struct {
	ID        ID         `json:"id"`
	UserID    ID         `json:"user_id"`
	Items     []CartItem `json:"items"`
	UpdatedAt time.Time  `json:"updated_at"`
	// SavedItems are set aside for later, newest first. They are never
	// checked out and hold no stock.
	SavedItems []SavedCartItem `json:"saved_items"`
	// Version counts the stored changes; a write from an older copy is refused.
	Version int64 `json:"-"`
	// Reminder is CartReminderWaiting until a worker decided about it.
	Reminder string `json:"-"`
}

// MaxSavedCartItems is how many lines one customer can save for later.
const MaxSavedCartItems = 50

// SavedCartItem is a cart line set aside for later, with the price and stock
// the product had when the cart was last read.
type SavedCartItem struct {
	ProductID   ID     `json:"product_id"`
	VariantID   string `json:"variant_id,omitempty"`
	VariantName string `json:"variant_name,omitempty"`
	SellerID    ID     `json:"seller_id,omitempty"`
	SellerName  string `json:"seller_name,omitempty"`
	Name        string `json:"name"`
	PriceSatang int64  `json:"price_satang"`
	// RegularPriceSatang is the price before a flash sale or quantity
	// discount; 0 without one.
	RegularPriceSatang int64  `json:"regular_price_satang,omitempty"`
	Image              string `json:"image"`
	Quantity           int    `json:"quantity"`
	// Stock is 0 when the line cannot be bought now: sold out, or the
	// product or variant is gone.
	Stock   int       `json:"stock"`
	SavedAt time.Time `json:"saved_at"`
}

// CartLineRequest names one line of a cart.
type CartLineRequest struct {
	ProductID string `json:"product_id"`
	VariantID string `json:"variant_id"`
}

type CartItem struct {
	ProductID   ID      `json:"product_id"`
	VariantID   string  `json:"variant_id,omitempty"`
	VariantSKU  string  `json:"variant_sku,omitempty"`
	VariantName string  `json:"variant_name,omitempty"`
	SellerID    ID      `json:"seller_id,omitempty"`
	SellerName  string  `json:"seller_name,omitempty"`
	Name        string  `json:"name"`
	Price       float64 `json:"price"`
	PriceSatang int64   `json:"price_satang"`
	Image       string  `json:"image"`
	Quantity    int     `json:"quantity"`
	// FlashSaleID marks a line priced by a flash sale, and
	// QuantityDiscountPercent one with enough units for the quantity
	// discount; RegularPriceSatang is then the price before it.
	FlashSaleID             ID    `json:"flash_sale_id,omitempty"`
	RegularPriceSatang      int64 `json:"regular_price_satang,omitempty"`
	QuantityDiscountPercent int   `json:"quantity_discount_percent,omitempty"`
	// BundleDiscountSatang is what bundles take off the whole line; only
	// checkouts and orders set it.
	BundleDiscountSatang int64 `json:"bundle_discount_satang,omitempty"`
}

// LineTotalSatang is what the line costs before vouchers.
func (i CartItem) LineTotalSatang() int64 {
	return i.PriceSatang*int64(i.Quantity) - i.BundleDiscountSatang
}

type CartQuantityRequest struct {
	ProductID          string `json:"product_id"`
	VariantID          string `json:"variant_id"`
	Quantity           int    `json:"quantity"`
	CouponCode         string `json:"coupon_code"`
	SellerCouponCode   string `json:"seller_coupon_code"`
	PlatformCouponCode string `json:"platform_coupon_code"`
	// AddressID selects an address-book entry; empty uses the default.
	AddressID string `json:"address_id"`
	// Note is for the shop; only buying now reads it.
	Note string `json:"note"`
	// Points is how many loyalty points buying now spends.
	Points int `json:"points"`
}

type CartCheckoutRequest struct {
	ProductIDs         []string                  `json:"product_ids"`
	Lines              []CartCheckoutLineRequest `json:"lines"`
	CouponCode         string                    `json:"coupon_code"`
	SellerCouponCode   string                    `json:"seller_coupon_code"`
	PlatformCouponCode string                    `json:"platform_coupon_code"`
	AddressID          string                    `json:"address_id"`
	Notes              []OrderNoteRequest        `json:"notes"`
	// Points is how many loyalty points to spend.
	Points int `json:"points"`
}

type CartCheckoutLineRequest struct {
	ProductID string `json:"product_id"`
	VariantID string `json:"variant_id"`
}
