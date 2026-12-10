package model

import (
	"time"
)

// AdminOperationsSummary is a compact, server-computed marketplace control
// plane. It intentionally exposes aggregate operational state instead of
// forcing the dashboard to download every order, coupon, and queue item.
type AdminOperationsSummary struct {
	Orders      AdminOrderSummary  `json:"orders"`
	Coupons     AdminCouponSummary `json:"coupons"`
	Queues      AdminQueueSummary  `json:"queues"`
	ReviewQueue AdminReviewSummary `json:"review_queue"`
	GeneratedAt time.Time          `json:"generated_at"`
}

// AdminPlatformStats is the compact persistence projection used by the legacy
// /admin/stats contract. Keeping it in the domain avoids loading full users,
// products, and orders merely to count and sum them.
type AdminPlatformStats struct {
	TotalUsers    int64
	TotalProducts int64
	TotalOrders   int64
	PaidGMVSatang int64
}

type AdminOrderSummary struct {
	Total            int64            `json:"total"`
	PaidGMVSatang    int64            `json:"paid_gmv_satang"`
	DiscountSatang   int64            `json:"discount_satang"`
	AwaitingPayment  int64            `json:"awaiting_payment"`
	AwaitingShipment int64            `json:"awaiting_shipment"`
	Statuses         map[string]int64 `json:"statuses"`
	PaymentStatuses  map[string]int64 `json:"payment_statuses"`
}

type AdminCouponSummary struct {
	Total                int64 `json:"total"`
	Active               int64 `json:"active"`
	Platform             int64 `json:"platform"`
	Seller               int64 `json:"seller"`
	RedeemedUses         int64 `json:"redeemed_uses"`
	ReservedUses         int64 `json:"reserved_uses"`
	BudgetSatang         int64 `json:"budget_satang"`
	RedeemedBudgetSatang int64 `json:"redeemed_budget_satang"`
	ReservedBudgetSatang int64 `json:"reserved_budget_satang"`
}

type AdminQueueSummary struct {
	NotificationOutbox map[string]int64 `json:"notification_outbox"`
	OldestPendingAt    *time.Time       `json:"oldest_pending_at,omitempty"`
	LastFailure        string           `json:"last_failure,omitempty"`
}

type AdminReviewSummary struct {
	OpenSupportTickets int64 `json:"open_support_tickets"`
	UrgentTickets      int64 `json:"urgent_tickets"`
	PendingRefunds     int64 `json:"pending_refunds"`
}

type AdminOrderQuery struct {
	Page          int
	Limit         int
	Status        string
	PaymentStatus string
}

// AdminOrderRow is the bounded list projection used by the control desk. Full
// line items remain available through the legacy detail/order contract.
type AdminOrderRow struct {
	ID                     ID                       `json:"id"`
	CustomerID             ID                       `json:"customer_id"`
	CustomerName           string                   `json:"customer_name"`
	SellerID               ID                       `json:"seller_id"`
	SellerName             string                   `json:"seller_name"`
	ItemCount              int64                    `json:"item_count"`
	SubtotalSatang         int64                    `json:"subtotal_satang"`
	DiscountSatang         int64                    `json:"discount_satang"`
	SellerDiscountSatang   int64                    `json:"seller_discount_satang"`
	PlatformDiscountSatang int64                    `json:"platform_discount_satang"`
	CouponApplications     []OrderCouponApplication `json:"coupon_applications"`
	TotalSatang            int64                    `json:"total_satang"`
	Status                 string                   `json:"status"`
	PaymentStatus          string                   `json:"payment_status"`
	PaymentProvider        string                   `json:"payment_provider,omitempty"`
	PaymentReference       string                   `json:"payment_reference,omitempty"`
	DeliveryAddress        string                   `json:"delivery_address"`
	ShippingMethod         string                   `json:"shipping_method"`
	ShippingCostSatang     int64                    `json:"shipping_cost_satang"`
	TrackingCarrier        string                   `json:"tracking_carrier,omitempty"`
	TrackingNumber         string                   `json:"tracking_number,omitempty"`
	ShippedAt              *time.Time               `json:"shipped_at,omitempty"`
	DeliveredAt            *time.Time               `json:"delivered_at,omitempty"`
	CreatedAt              time.Time                `json:"created_at"`
	UpdatedAt              time.Time                `json:"updated_at"`
}

type AdminOrderPage struct {
	Items []AdminOrderRow `json:"items"`
	Meta  PageMeta        `json:"meta"`
}

type AdminCouponRedemption struct {
	ID             ID         `json:"id"`
	UserID         ID         `json:"user_id"`
	UserName       string     `json:"user_name"`
	UserEmail      string     `json:"user_email"`
	CheckoutKey    string     `json:"checkout_key"`
	DiscountSatang int64      `json:"discount_satang"`
	Status         string     `json:"status"`
	ReservedAt     time.Time  `json:"reserved_at"`
	RedeemedAt     *time.Time `json:"redeemed_at,omitempty"`
	ReleasedAt     *time.Time `json:"released_at,omitempty"`
	CreatedAt      time.Time  `json:"created_at"`
}

type AdminCouponRedemptionPage struct {
	Coupon Coupon                  `json:"coupon"`
	Items  []AdminCouponRedemption `json:"items"`
	Meta   PageMeta                `json:"meta"`
}

type CreateAdminAccountRequest struct {
	Name     string `json:"name"`
	Lastname string `json:"lastname"`
	Email    string `json:"email"`
	Password string `json:"password"`
}

// Admin access levels an admin manager can give another admin. None removes
// admin access and leaves an ordinary customer account.
const (
	AdminAccessAdmin   = "admin"
	AdminAccessManager = "admin_manager"
	AdminAccessNone    = "none"
)

// AdminAccessRequest changes another admin's access. The manager confirms it
// with their own current password and records a reason in the audit log.
type AdminAccessRequest struct {
	Access          string `json:"access"`
	Reason          string `json:"reason"`
	CurrentPassword string `json:"current_password"`
}

// AdminAccessChange is the outcome of an access change.
type AdminAccessChange struct {
	UserID         ID       `json:"user_id"`
	Access         string   `json:"access"`
	Role           []string `json:"role"`
	SessionsEnded  bool     `json:"sessions_ended"`
	PreviousAccess string   `json:"previous_access"`
}

type AdminActor struct {
	ID        ID
	RequestID string
	TraceID   string
}

type AdminAuditLog struct {
	ID         ID                `json:"id"`
	ActorID    ID                `json:"actor_id"`
	ActorEmail string            `json:"actor_email"`
	RequestID  string            `json:"request_id,omitempty"`
	TraceID    string            `json:"trace_id,omitempty"`
	Action     string            `json:"action"`
	TargetType string            `json:"target_type"`
	TargetID   ID                `json:"target_id"`
	Metadata   map[string]string `json:"metadata,omitempty"`
	CreatedAt  time.Time         `json:"created_at"`
}

type AdminAuditPage struct {
	Items []AdminAuditLog `json:"items"`
	Meta  PageMeta        `json:"meta"`
}

type AdminAuditQuery struct {
	Page      int
	Limit     int
	Reference string
}
