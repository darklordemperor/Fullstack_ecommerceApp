package model

import (
	"strings"
	"time"
	"unicode"
)

const (
	SellerProfileStatusActive    = "active"
	SellerProfileStatusSuspended = "suspended"
)

// SellerProfile is the intentionally public shop projection. Sensitive user
// fields such as email, home address, password, and taxpayer number never enter
// this collection or its API response.
type SellerProfile struct {
	ID             ID     `json:"id"`
	SellerID       ID     `json:"seller_id"`
	Slug           string `json:"slug"`
	ShopName       string `json:"shop_name"`
	LogoURL        string `json:"logo_url,omitempty"`
	BannerURL      string `json:"banner_url,omitempty"`
	Description    string `json:"description,omitempty"`
	Location       string `json:"location,omitempty"`
	ShippingPolicy string `json:"shipping_policy,omitempty"`
	ReturnPolicy   string `json:"return_policy,omitempty"`
	// ShippingFeeSatang is charged once per order from this shop; orders whose
	// merchandise subtotal reaches FreeShippingMinSatang (when set) ship free.
	ShippingFeeSatang     int64 `json:"shipping_fee_satang"`
	FreeShippingMinSatang int64 `json:"free_shipping_min_satang"`
	// The shop's DeliveryTimes; all 0 while it did not say.
	PackingDays     int `json:"packing_days"`
	DeliveryMinDays int `json:"delivery_min_days"`
	DeliveryMaxDays int `json:"delivery_max_days"`
	// The shop's DaysOff.
	ClosedWeekdays []int    `json:"closed_weekdays,omitempty"`
	ClosedDates    []string `json:"closed_dates,omitempty"`
	// HolidayUntil is the Bangkok day the shop takes orders again; empty
	// while it is open.
	HolidayUntil   string    `json:"holiday_until,omitempty"`
	HolidayMessage string    `json:"holiday_message,omitempty"`
	Status         string    `json:"status"`
	Verified       bool      `json:"verified"`
	Preferred      bool      `json:"preferred"`
	FollowerCount  int64     `json:"follower_count"`
	JoinedAt       time.Time `json:"joined_at"`
	CreatedAt      time.Time `json:"created_at"`
	UpdatedAt      time.Time `json:"updated_at"`
}

// DeliveryTimes returns the shop's times as one value.
func (p SellerProfile) DeliveryTimes() DeliveryTimes {
	return DeliveryTimes{PackingDays: p.PackingDays, MinDays: p.DeliveryMinDays, MaxDays: p.DeliveryMaxDays}
}

// DaysOff returns the days the shop packs nothing as one value.
func (p SellerProfile) DaysOff() ShopDaysOff {
	return ShopDaysOff{Weekdays: p.ClosedWeekdays, Dates: p.ClosedDates}
}

type SellerProfileView struct {
	SellerProfile
	// When an order placed today should arrive; empty if the shop did not say.
	EstimatedDeliveryFrom  string              `json:"estimated_delivery_from,omitempty"`
	EstimatedDeliveryUntil string              `json:"estimated_delivery_until,omitempty"`
	ProductCount           int64               `json:"product_count"`
	Categories             []string            `json:"categories"`
	Metrics                SellerPublicMetrics `json:"metrics"`
}

type SellerProfileRequest struct {
	Description           string `json:"description"`
	LogoURL               string `json:"logo_url"`
	BannerURL             string `json:"banner_url"`
	Location              string `json:"location"`
	ShippingPolicy        string `json:"shipping_policy"`
	ReturnPolicy          string `json:"return_policy"`
	ShippingFeeSatang     int64  `json:"shipping_fee_satang"`
	FreeShippingMinSatang int64  `json:"free_shipping_min_satang"`
	// Older apps send no delivery times; leaving all three out keeps them.
	PackingDays     *int `json:"packing_days"`
	DeliveryMinDays *int `json:"delivery_min_days"`
	DeliveryMaxDays *int `json:"delivery_max_days"`
	// Leaving one out keeps it; an empty list clears it.
	ClosedWeekdays []int    `json:"closed_weekdays"`
	ClosedDates    []string `json:"closed_dates"`
}

// DeliveryTimes reports false when the request does not change them.
func (r SellerProfileRequest) DeliveryTimes() (DeliveryTimes, bool) {
	if r.PackingDays == nil && r.DeliveryMinDays == nil && r.DeliveryMaxDays == nil {
		return DeliveryTimes{}, false
	}
	days := func(value *int) int {
		if value == nil {
			return 0
		}
		return *value
	}
	return DeliveryTimes{
		PackingDays: days(r.PackingDays), MinDays: days(r.DeliveryMinDays), MaxDays: days(r.DeliveryMaxDays),
	}, true
}

type SellerPublicMetrics struct {
	RatingAverage      float64 `json:"rating_average"`
	RatingCount        int64   `json:"rating_count"`
	UnitsSold          int64   `json:"units_sold"`
	ResponseRate       float64 `json:"response_rate"`
	OnTimeShippingRate float64 `json:"on_time_shipping_rate"`
	AverageShipHours   float64 `json:"average_ship_hours"`
}

type SellerProfileQuery struct {
	Search string
	Sort   string
	Page   int
	Limit  int
}

type SellerProfilePage struct {
	Items []SellerProfile `json:"items"`
	Meta  PageMeta        `json:"meta"`
}

type FollowedSeller struct {
	SellerProfile
	NotificationsEnabled bool `json:"notifications_enabled"`
}

type FollowedSellerPage struct {
	Items []FollowedSeller `json:"items"`
	Meta  PageMeta         `json:"meta"`
}

type SellerFollow struct {
	ID                   ID
	UserID               ID
	SellerID             ID
	NotificationsEnabled bool
	CreatedAt            time.Time
	UpdatedAt            time.Time
}

type SellerFollowStatus struct {
	SellerID             ID     `json:"seller_id"`
	Following            bool   `json:"following"`
	NotificationsEnabled bool   `json:"notifications_enabled"`
	FollowerCount        int64  `json:"follower_count"`
	RewardCouponCode     string `json:"reward_coupon_code,omitempty"`
}

type SellerFollowNotificationRequest struct {
	Enabled bool `json:"enabled"`
}

type SellerFollowReward struct {
	ID        ID
	UserID    ID
	SellerID  ID
	CouponID  ID
	Code      string
	CreatedAt time.Time
}

// SellerSlug returns a stable URL-safe slug. The ObjectID suffix guarantees
// uniqueness even when multiple shops use the same display name.
func SellerSlug(shopName string, sellerID ID) string {
	var builder strings.Builder
	previousDash := false
	for _, r := range strings.ToLower(strings.TrimSpace(shopName)) {
		if unicode.IsLetter(r) || unicode.IsDigit(r) {
			if r <= unicode.MaxASCII {
				builder.WriteRune(r)
				previousDash = false
			}
			continue
		}
		if builder.Len() > 0 && !previousDash {
			builder.WriteByte('-')
			previousDash = true
		}
	}
	base := strings.Trim(builder.String(), "-")
	if len(base) > 48 {
		base = strings.TrimRight(base[:48], "-")
	}
	if base == "" {
		base = "shop"
	}
	id := sellerID.Hex()
	return base + "-" + id[len(id)-8:]
}

// Shipping fee bounds for one order: up to 1,000 baht, and a free-shipping
// threshold up to 1,000,000 baht.
const (
	MaxShippingFeeSatang     = 100_000
	MaxFreeShippingMinSatang = 100_000_000
)

// ShippingRate is a shop's delivery charge per order.
type ShippingRate struct {
	FeeSatang             int64
	FreeShippingMinSatang int64
	// HolidayUntil is set while the shop takes no orders.
	HolidayUntil string
	Delivery     DeliveryTimes
	DaysOff      ShopDaysOff
}

// FeeFor returns the charge for an order whose merchandise subtotal (before
// discounts) is subtotalSatang.
func (r ShippingRate) FeeFor(subtotalSatang int64) int64 {
	if r.FeeSatang <= 0 {
		return 0
	}
	if r.FreeShippingMinSatang > 0 && subtotalSatang >= r.FreeShippingMinSatang {
		return 0
	}
	return r.FeeSatang
}

// SellerShippingQuote is the delivery charge one shop's order would carry.
type SellerShippingQuote struct {
	SellerID              ID     `json:"seller_id"`
	SellerName            string `json:"seller_name"`
	SubtotalSatang        int64  `json:"subtotal_satang"`
	ShippingSatang        int64  `json:"shipping_satang"`
	FreeShippingMinSatang int64  `json:"free_shipping_min_satang"`
	// HolidayUntil is set while the shop takes no orders.
	HolidayUntil string `json:"holiday_until,omitempty"`
	// When an order placed today should arrive; empty if the shop did not say.
	EstimatedDeliveryFrom  string `json:"estimated_delivery_from,omitempty"`
	EstimatedDeliveryUntil string `json:"estimated_delivery_until,omitempty"`
}

// ShippingQuote is the delivery charge for a prospective checkout.
type ShippingQuote struct {
	Sellers        []SellerShippingQuote `json:"sellers"`
	ShippingSatang int64                 `json:"shipping_satang"`
	// BundleDiscountSatang is what the shops' bundles take off the products.
	BundleDiscountSatang int64 `json:"bundle_discount_satang"`
}
