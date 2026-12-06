package model

import "time"

// Flash sale statuses, derived from the time window, the remaining sale
// units and cancellation.
const (
	FlashSaleStatusScheduled = "scheduled"
	FlashSaleStatusActive    = "active"
	FlashSaleStatusSoldOut   = "sold_out"
	FlashSaleStatusEnded     = "ended"
	FlashSaleStatusCancelled = "cancelled"
)

// Flash sale limits.
const (
	FlashSaleMinDiscountPercent  = 5
	FlashSaleMaxDiscountPercent  = 90
	FlashSaleMaxUnits            = 10000
	FlashSaleMaxPerCustomer      = 10
	FlashSaleMinDuration         = 15 * time.Minute
	FlashSaleMaxDuration         = 7 * 24 * time.Hour
	FlashSaleMaxLeadTime         = 30 * 24 * time.Hour
	FlashSaleStartGracePeriod    = 5 * time.Minute
	FlashSaleClaimStatusReserved = "reserved"
	FlashSaleClaimStatusRedeemed = "redeemed"
	FlashSaleClaimStatusReleased = "released"
)

// FlashSale sells a limited number of units of one product at a percentage
// off for a time window. Each customer may buy at most PerCustomerLimit
// sale units. When RemainingUnits reaches zero the product goes back to its
// regular price.
type FlashSale struct {
	ID               ID         `json:"id"`
	SellerID         ID         `json:"seller_id"`
	ProductID        ID         `json:"product_id"`
	ProductName      string     `json:"product_name"`
	DiscountPercent  int        `json:"discount_percent"`
	QuantityLimit    int        `json:"quantity_limit"`
	RemainingUnits   int        `json:"remaining_units"`
	PerCustomerLimit int        `json:"per_customer_limit"`
	StartsAt         time.Time  `json:"starts_at"`
	EndsAt           time.Time  `json:"ends_at"`
	CancelledAt      *time.Time `json:"cancelled_at,omitempty"`
	CreatedAt        time.Time  `json:"created_at"`
	UpdatedAt        time.Time  `json:"updated_at"`
}

// StatusAt reports the sale's status at a moment.
func (s FlashSale) StatusAt(now time.Time) string {
	switch {
	case s.CancelledAt != nil:
		return FlashSaleStatusCancelled
	case now.Before(s.StartsAt):
		return FlashSaleStatusScheduled
	case !now.Before(s.EndsAt):
		return FlashSaleStatusEnded
	case s.RemainingUnits <= 0:
		return FlashSaleStatusSoldOut
	default:
		return FlashSaleStatusActive
	}
}

// Offer is how a product shows the sale while it is active.
func (s FlashSale) Offer(regularPriceSatang int64) *ProductFlashSale {
	sale := FlashSalePrice(regularPriceSatang, s.DiscountPercent)
	return &ProductFlashSale{
		ID: s.ID, DiscountPercent: s.DiscountPercent,
		SalePriceSatang: sale, SalePrice: float64(sale) / 100,
		RemainingUnits: s.RemainingUnits, QuantityLimit: s.QuantityLimit,
		PerCustomerLimit: s.PerCustomerLimit, EndsAt: s.EndsAt,
	}
}

// FlashSalePrice takes a percentage off a price, rounding half up to the
// satang. Clients use the same formula for variant prices.
func FlashSalePrice(regularSatang int64, discountPercent int) int64 {
	return (regularSatang*int64(100-discountPercent) + 50) / 100
}

// ProductFlashSale is the active sale attached to a product response. The
// sale price is for the product's base price; a variant's sale price takes
// the same percentage off the variant price.
type ProductFlashSale struct {
	ID               ID        `json:"id"`
	DiscountPercent  int       `json:"discount_percent"`
	SalePriceSatang  int64     `json:"sale_price_satang"`
	SalePrice        float64   `json:"sale_price"`
	RemainingUnits   int       `json:"remaining_units"`
	QuantityLimit    int       `json:"quantity_limit"`
	PerCustomerLimit int       `json:"per_customer_limit"`
	EndsAt           time.Time `json:"ends_at"`
}

// FlashSaleRequest is POST /seller/flash-sales.
type FlashSaleRequest struct {
	ProductID        string    `json:"product_id"`
	DiscountPercent  int       `json:"discount_percent"`
	QuantityLimit    int       `json:"quantity_limit"`
	PerCustomerLimit int       `json:"per_customer_limit"`
	StartsAt         time.Time `json:"starts_at"`
	EndsAt           time.Time `json:"ends_at"`
}

// FlashSaleView is a sale with its current status, for seller and admin
// lists.
type FlashSaleView struct {
	FlashSale
	Status string `json:"status"`
}

// FlashSaleClaim holds sale units for one checkout until its payment
// succeeds (redeemed) or the checkout is cancelled or expires (released).
type FlashSaleClaim struct {
	ID         ID        `json:"id"`
	SaleID     ID        `json:"sale_id"`
	UserID     ID        `json:"user_id"`
	CheckoutID ID        `json:"checkout_id"`
	Quantity   int       `json:"quantity"`
	Status     string    `json:"status"`
	CreatedAt  time.Time `json:"created_at"`
	UpdatedAt  time.Time `json:"updated_at"`
}
