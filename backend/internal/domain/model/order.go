package model

import (
	"time"
)

type Order struct {
	ID                     ID         `json:"id"`
	CustomerID             ID         `json:"customer_id"`
	CustomerName           string     `json:"customer_name"`
	SellerID               ID         `json:"seller_id"`
	SellerName             string     `json:"seller_name"`
	Items                  []CartItem `json:"items"`
	SubtotalSatang         int64      `json:"subtotal_satang"`
	DiscountSatang         int64      `json:"discount_satang"`
	SellerDiscountSatang   int64      `json:"seller_discount_satang"`
	PlatformDiscountSatang int64      `json:"platform_discount_satang"`
	// PointsDiscountSatang is the part of PlatformDiscountSatang paid with points.
	PointsDiscountSatang int64                    `json:"points_discount_satang,omitempty"`
	CouponCode           string                   `json:"coupon_code,omitempty"`
	CouponApplications   []OrderCouponApplication `json:"coupon_applications"`
	Total                float64                  `json:"total"`
	TotalSatang          int64                    `json:"total_satang"`
	Status               string                   `json:"status"`
	PaymentStatus        string                   `json:"payment_status"`
	PaymentProvider      string                   `json:"payment_provider,omitempty"`
	PaymentReference     string                   `json:"payment_reference,omitempty"`
	DeliveryAddress      string                   `json:"delivery_address"`
	ShippingAddress      *ShippingAddress         `json:"shipping_address,omitempty"`
	// CustomerNote is what the customer wrote to the shop at checkout.
	CustomerNote       string `json:"customer_note,omitempty"`
	ShippingMethod     string `json:"shipping_method"`
	ShippingCostSatang int64  `json:"shipping_cost_satang"`
	// The first and last Bangkok day the customer was told at checkout. Later
	// changes to the shop's delivery times leave them as they were.
	EstimatedDeliveryFrom  string `json:"estimated_delivery_from,omitempty"`
	EstimatedDeliveryUntil string `json:"estimated_delivery_until,omitempty"`
	// ShipBy is the Bangkok day the shop should hand the parcel over to keep
	// those dates; ShipAlert says who is told next when it does not.
	ShipBy          string `json:"ship_by,omitempty"`
	ShipAlert       string `json:"-"`
	TrackingCarrier string `json:"tracking_carrier,omitempty"`
	TrackingNumber  string `json:"tracking_number,omitempty"`
	// ParcelEvents are the steps an automatically followed parcel reached.
	ParcelEvents []ParcelEvent `json:"parcel_events,omitempty"`
	// Status times for the customer timeline. Orders placed before these
	// were recorded leave them empty.
	PaidAt       *time.Time `json:"paid_at,omitempty"`
	ProcessingAt *time.Time `json:"processing_at,omitempty"`
	ShippedAt    *time.Time `json:"shipped_at,omitempty"`
	DeliveredAt  *time.Time `json:"delivered_at,omitempty"`
	CancelledAt  *time.Time `json:"cancelled_at,omitempty"`
	// CancelReason says why a cancelled order was cancelled; empty when the
	// customer gave no reason, and on orders cancelled before it was asked.
	CancelReason string `json:"cancel_reason,omitempty"`
	// SplitFrom is the order these lines were bought in, when its shop
	// cancelled only them.
	SplitFrom  ID         `json:"split_from,omitempty"`
	RefundedAt *time.Time `json:"refunded_at,omitempty"`
	// RefundedSatang is what a partial refund paid back (the order stays
	// delivered); RefundedItemsSatang is the value of the items it covered,
	// before discounts, for the seller ledger.
	RefundedSatang      int64 `json:"refunded_satang,omitempty"`
	RefundedItemsSatang int64 `json:"-"`
	// PointsDueAt is when the order's loyalty points are worked out next.
	PointsDueAt    *time.Time `json:"-"`
	IdempotencyKey string     `json:"-"`
	// Language is the app's language at checkout, for the order's emails.
	Language  string    `json:"-"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type OrderCouponApplication struct {
	CouponID       ID     `json:"coupon_id"`
	Code           string `json:"code"`
	OwnerType      string `json:"owner_type"`
	CouponType     string `json:"coupon_type"`
	FundedBy       string `json:"funded_by"`
	StackingGroup  string `json:"stacking_group"`
	DiscountSatang int64  `json:"discount_satang"`
}

const (
	OrderStatusPendingPayment = "pending_payment"
	OrderStatusPaid           = "paid"
	OrderStatusProcessing     = "processing"
	OrderStatusShipped        = "shipped"
	OrderStatusDelivered      = "delivered"
	OrderStatusCancelled      = "cancelled"
	OrderStatusRefunded       = "refunded"

	PaymentStatusPending  = "pending"
	PaymentStatusPaid     = "paid"
	PaymentStatusFailed   = "failed"
	PaymentStatusRefunded = "refunded"
)

type FulfillmentRequest struct {
	Status          string `json:"status"`
	TrackingCarrier string `json:"tracking_carrier"`
	TrackingNumber  string `json:"tracking_number"`
}
