package model

import (
	"time"
)

type Cart struct {
	ID        ID         `json:"id"`
	UserID    ID         `json:"user_id"`
	Items     []CartItem `json:"items"`
	UpdatedAt time.Time  `json:"updated_at"`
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
	// FlashSaleID marks a line priced by a flash sale; RegularPriceSatang
	// is then the price before the sale.
	FlashSaleID        ID    `json:"flash_sale_id,omitempty"`
	RegularPriceSatang int64 `json:"regular_price_satang,omitempty"`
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
}

type CartCheckoutRequest struct {
	ProductIDs         []string                  `json:"product_ids"`
	Lines              []CartCheckoutLineRequest `json:"lines"`
	CouponCode         string                    `json:"coupon_code"`
	SellerCouponCode   string                    `json:"seller_coupon_code"`
	PlatformCouponCode string                    `json:"platform_coupon_code"`
	AddressID          string                    `json:"address_id"`
}

type CartCheckoutLineRequest struct {
	ProductID string `json:"product_id"`
	VariantID string `json:"variant_id"`
}
