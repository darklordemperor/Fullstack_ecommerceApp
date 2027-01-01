package model

import (
	"time"
)

type WishlistEntry struct {
	ID        ID        `json:"id"`
	UserID    ID        `json:"-"`
	ProductID ID        `json:"product_id"`
	CreatedAt time.Time `json:"created_at"`
}

type RecentlyViewedEntry struct {
	ID        ID        `json:"id"`
	UserID    ID        `json:"-"`
	ProductID ID        `json:"product_id"`
	ViewCount int64     `json:"view_count"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type Review struct {
	ID               ID     `json:"id"`
	ProductID        ID     `json:"product_id"`
	CustomerID       ID     `json:"-"`
	CustomerName     string `json:"customer_name"`
	Rating           int    `json:"rating"`
	Title            string `json:"title"`
	Body             string `json:"body"`
	VerifiedPurchase bool   `json:"verified_purchase"`
	// Photos the customer attached; never nil. Erasure removes them.
	Photos []ReviewPhoto `json:"photos"`
	// SellerID is the shop that sells the product; the only one to reply.
	SellerID ID `json:"-"`
	// SellerReply is the shop's one public reply; empty without one.
	SellerReply     string     `json:"seller_reply,omitempty"`
	SellerRepliedAt *time.Time `json:"seller_replied_at,omitempty"`
	// HelpfulCount is how many customers marked the review as helpful.
	HelpfulCount int64     `json:"helpful_count"`
	CreatedAt    time.Time `json:"created_at"`
	UpdatedAt    time.Time `json:"updated_at"`
}

// MaxReviewPhotos bounds the photos on one review.
const MaxReviewPhotos = 3

// ReviewPhoto is an uploaded review photo and its list-size thumbnail.
type ReviewPhoto struct {
	URL          string `json:"url"`
	ThumbnailURL string `json:"thumbnail_url"`
}

type ReviewRequest struct {
	Rating int    `json:"rating"`
	Title  string `json:"title"`
	Body   string `json:"body"`
	// Photos are URLs returned by the review photo upload, at most
	// MaxReviewPhotos. Saving a review replaces its photos with this list.
	Photos []string `json:"photos"`
}

const (
	ReviewEligibilityEligible                  = "eligible"
	ReviewEligibilityDeliveredPurchaseRequired = "delivered_purchase_required"
)

// ReviewEligibility is the compact authenticated projection used by product
// detail screens before offering the review form. Review submission still
// performs the same delivered-purchase check to prevent client-side bypasses.
type ReviewEligibility struct {
	Eligible bool   `json:"eligible"`
	Reason   string `json:"reason"`
}

type ReviewSummary struct {
	Average float64 `json:"average"`
	Count   int64   `json:"count"`
	// Stars counts the reviews per rating, from "1" to "5".
	Stars map[string]int64 `json:"stars"`
	// WithPhotos counts the reviews that have a photo.
	WithPhotos int64 `json:"with_photos"`
}

// ReviewPage is one page of a product's reviews. Meta follows the filter;
// Summary always covers every review of the product.
type ReviewPage struct {
	Items   []Review      `json:"items"`
	Meta    PageMeta      `json:"meta"`
	Summary ReviewSummary `json:"summary"`
}

const (
	CouponDiscountPercent = "percent"
	CouponDiscountFixed   = "fixed"

	CouponOwnerPlatform = "platform"
	CouponOwnerSeller   = "seller"

	CouponTypePlatform = "platform"
	CouponTypeShop     = "shop"
	CouponTypeProduct  = "product"

	CouponScopeAll      = "all"
	CouponScopeProducts = "products"

	CouponFundedByPlatform = "platform"
	CouponFundedBySeller   = "seller"

	CouponStackingGroupPlatform = "platform"
	CouponStackingGroupSeller   = "seller"

	CouponStatusDraft     = "draft"
	CouponStatusScheduled = "scheduled"
	CouponStatusActive    = "active"
	CouponStatusPaused    = "paused"
	CouponStatusExhausted = "exhausted"
	CouponStatusExpired   = "expired"

	CouponVisibilityPublic    = "public"
	CouponVisibilityCodeOnly  = "code_only"
	CouponVisibilityFollowers = "followers"

	CouponUsageReserved = "reserved"
	CouponUsageRedeemed = "redeemed"
	CouponUsageReleased = "released"
)

type Coupon struct {
	ID                   ID        `json:"id"`
	Code                 string    `json:"code"`
	Description          string    `json:"description"`
	OwnerType            string    `json:"owner_type"`
	OwnerID              *ID       `json:"owner_id,omitempty"`
	CreatedByID          *ID       `json:"created_by_id,omitempty"`
	CreatedByRole        string    `json:"created_by_role"`
	CouponType           string    `json:"coupon_type"`
	ScopeType            string    `json:"scope_type"`
	ProductIDs           []ID      `json:"product_ids"`
	FundedBy             string    `json:"funded_by"`
	StackingGroup        string    `json:"stacking_group"`
	Status               string    `json:"status"`
	Visibility           string    `json:"visibility"`
	DiscountType         string    `json:"discount_type"`
	DiscountValue        int64     `json:"discount_value"`
	MaxDiscountSatang    int64     `json:"max_discount_satang"`
	MinSpendSatang       int64     `json:"min_spend_satang"`
	MaxUses              int64     `json:"max_uses"`
	UsedCount            int64     `json:"used_count"`
	ReservedCount        int64     `json:"reserved_count"`
	PerUserLimit         int64     `json:"per_user_limit"`
	BudgetSatang         int64     `json:"budget_satang"`
	ReservedBudgetSatang int64     `json:"reserved_budget_satang"`
	RedeemedBudgetSatang int64     `json:"redeemed_budget_satang"`
	Active               bool      `json:"active"`
	StartsAt             time.Time `json:"starts_at"`
	EndsAt               time.Time `json:"ends_at"`
	CreatedAt            time.Time `json:"created_at"`
	UpdatedAt            time.Time `json:"updated_at"`
}

type CouponRequest struct {
	Code              string    `json:"code"`
	Description       string    `json:"description"`
	CouponType        string    `json:"coupon_type"`
	ScopeType         string    `json:"scope_type"`
	ProductIDs        []string  `json:"product_ids"`
	Status            string    `json:"status"`
	Visibility        string    `json:"visibility"`
	DiscountType      string    `json:"discount_type"`
	DiscountValue     int64     `json:"discount_value"`
	MaxDiscountSatang int64     `json:"max_discount_satang"`
	MinSpendSatang    int64     `json:"min_spend_satang"`
	MaxUses           int64     `json:"max_uses"`
	PerUserLimit      int64     `json:"per_user_limit"`
	BudgetSatang      int64     `json:"budget_satang"`
	Active            bool      `json:"active"`
	StartsAt          time.Time `json:"starts_at"`
	EndsAt            time.Time `json:"ends_at"`
}

type CouponQuote struct {
	CouponID               ID     `json:"coupon_id"`
	Code                   string `json:"code"`
	OwnerType              string `json:"owner_type"`
	OwnerID                *ID    `json:"owner_id,omitempty"`
	CouponType             string `json:"coupon_type"`
	FundedBy               string `json:"funded_by"`
	StackingGroup          string `json:"stacking_group"`
	ProductIDs             []ID   `json:"product_ids"`
	SubtotalSatang         int64  `json:"subtotal_satang"`
	EligibleSubtotalSatang int64  `json:"eligible_subtotal_satang"`
	DiscountSatang         int64  `json:"discount_satang"`
	TotalSatang            int64  `json:"total_satang"`
}

// CouponSelection preserves the legacy single coupon_code contract while
// allowing one seller-funded and one platform-funded coupon to be selected.
// LegacyCode cannot be combined with either explicit group.
type CouponSelection struct {
	LegacyCode   string `json:"coupon_code"`
	SellerCode   string `json:"seller_coupon_code"`
	PlatformCode string `json:"platform_coupon_code"`
}

type CouponStackQuote struct {
	Applications           []CouponQuote `json:"applications"`
	SubtotalSatang         int64         `json:"subtotal_satang"`
	SellerDiscountSatang   int64         `json:"seller_discount_satang"`
	PlatformDiscountSatang int64         `json:"platform_discount_satang"`
	TotalDiscountSatang    int64         `json:"total_discount_satang"`
	// BundleDiscountSatang comes off the subtotal before the vouchers.
	BundleDiscountSatang int64 `json:"bundle_discount_satang"`
	TotalSatang          int64 `json:"total_satang"`
}

type CouponStackQuoteRequest struct {
	CouponSelection
	Lines []CouponQuoteLineRequest `json:"lines"`
}

type CouponStatusRequest struct {
	Status string `json:"status"`
}

type CouponQuoteRequest struct {
	Code           string                   `json:"code"`
	SubtotalSatang int64                    `json:"subtotal_satang"`
	Lines          []CouponQuoteLineRequest `json:"lines"`
}

type CouponQuoteLineRequest struct {
	ProductID string `json:"product_id"`
	VariantID string `json:"variant_id"`
	Quantity  int    `json:"quantity"`
}

type CouponRedemption struct {
	ID             ID
	CouponID       ID
	UserID         ID
	CheckoutKey    string
	DiscountSatang int64
	Status         string
	ReservedAt     time.Time
	RedeemedAt     *time.Time
	ReleasedAt     *time.Time
	CreatedAt      time.Time
	UpdatedAt      time.Time
}

// CouponLine is a server-priced checkout line used for scope eligibility.
// The public quote endpoint never supplies these prices as an authority.
type CouponLine struct {
	ProductID      ID
	SellerID       ID
	SubtotalSatang int64
}

const (
	NotificationTypePayment      = "payment"
	NotificationTypeShipment     = "shipment"
	NotificationTypeSupport      = "support"
	NotificationTypeRefund       = "refund"
	NotificationTypeProduct      = "product"
	NotificationTypeVoucher      = "voucher"
	NotificationTypeFollowReward = "follow_reward"
)

type AppNotification struct {
	ID        ID                `json:"id"`
	UserID    ID                `json:"-"`
	Type      string            `json:"type"`
	Title     string            `json:"title"`
	Body      string            `json:"body"`
	Data      map[string]string `json:"data"`
	DedupeKey string            `json:"-"`
	ReadAt    *time.Time        `json:"read_at,omitempty"`
	CreatedAt time.Time         `json:"created_at"`
	// Push delivery state, set when the notification is stored and kept off
	// the API. PushAvailableAt is when a worker may next claim it.
	PushState       string     `json:"-"`
	PushAttempts    int        `json:"-"`
	PushAvailableAt *time.Time `json:"-"`
	// The same for the order email that goes with the notification; empty when
	// there is none.
	EmailState       string     `json:"-"`
	EmailAttempts    int        `json:"-"`
	EmailAvailableAt *time.Time `json:"-"`
	// EmailTo is an address the email goes to instead of the account's. It is
	// forgotten once the email is done.
	EmailTo string `json:"-"`
}

const (
	NotificationOutboxPending    = "pending"
	NotificationOutboxProcessing = "processing"
	NotificationOutboxCompleted  = "completed"
	NotificationOutboxFailed     = "failed"
	// NotificationOutboxDead is a dead letter: an event that failed too many
	// times is no longer retried until an admin replays it.
	NotificationOutboxDead = "dead"
)

// AdminOutboxEvent is the admin view of a dead-lettered or failing outbox
// event; its notification text stays out of the list.
type AdminOutboxEvent struct {
	ID        ID        `json:"id"`
	EventKey  string    `json:"event_key"`
	SellerID  ID        `json:"seller_id"`
	Type      string    `json:"type"`
	Status    string    `json:"status"`
	Attempts  int       `json:"attempts"`
	LastError string    `json:"last_error"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

type AdminOutboxEventPage struct {
	Items []AdminOutboxEvent `json:"items"`
	Meta  PageMeta           `json:"meta"`
}

type NotificationOutboxEvent struct {
	ID          ID
	EventKey    string
	SellerID    ID
	Type        string
	Title       string
	Body        string
	Data        map[string]string
	Status      string
	Attempts    int
	AvailableAt time.Time
	LeaseUntil  *time.Time
	WorkerID    string
	LastError   string
	CreatedAt   time.Time
	UpdatedAt   time.Time
}

// ShopVoucher is the safe public coupon projection. Budget, usage counters,
// owner internals, and redemption state are deliberately excluded.
type ShopVoucher struct {
	ID                ID        `json:"id"`
	Code              string    `json:"code"`
	Description       string    `json:"description"`
	CouponType        string    `json:"coupon_type"`
	DiscountType      string    `json:"discount_type"`
	DiscountValue     int64     `json:"discount_value"`
	MaxDiscountSatang int64     `json:"max_discount_satang"`
	MinSpendSatang    int64     `json:"min_spend_satang"`
	StartsAt          time.Time `json:"starts_at"`
	EndsAt            time.Time `json:"ends_at"`
}

type NotificationPage struct {
	Items       []AppNotification `json:"items"`
	Meta        PageMeta          `json:"meta"`
	UnreadCount int64             `json:"unread_count"`
}

type SellerDailyMetric struct {
	Date          string `json:"date"`
	Orders        int64  `json:"orders"`
	RevenueSatang int64  `json:"revenue_satang"`
}

type SellerProductMetric struct {
	ProductID   ID     `json:"product_id"`
	Name        string `json:"name"`
	UnitsSold   int64  `json:"units_sold"`
	SalesSatang int64  `json:"sales_satang"`
}

// ProductReturnUnits is how many units of one product came back for one
// reason, from returns of orders bought in an analytics window.
type ProductReturnUnits struct {
	ProductID ID
	Name      string
	Reason    string
	Units     int64
}

// ReturnReasonUnits is one reason's share of a product's returned units.
type ReturnReasonUnits struct {
	Reason string `json:"reason"`
	Units  int64  `json:"units"`
}

// SellerProductReturns is one product's returns: of the units bought in the
// window, how many customers sent back (declined and cancelled returns do
// not count), and why.
type SellerProductReturns struct {
	ProductID     ID     `json:"product_id"`
	Name          string `json:"name"`
	UnitsSold     int64  `json:"units_sold"`
	UnitsReturned int64  `json:"units_returned"`
	// ReturnRateBps is returned units per 10,000 sold, rounded half up.
	ReturnRateBps int64               `json:"return_rate_bps"`
	Reasons       []ReturnReasonUnits `json:"reasons"`
}

type SellerAnalytics struct {
	From               time.Time             `json:"from"`
	To                 time.Time             `json:"to"`
	TotalProducts      int64                 `json:"total_products"`
	LowStockProducts   int64                 `json:"low_stock_products"`
	PaidOrders         int64                 `json:"paid_orders"`
	UnitsSold          int64                 `json:"units_sold"`
	RevenueSatang      int64                 `json:"revenue_satang"`
	AverageOrderSatang int64                 `json:"average_order_satang"`
	Daily              []SellerDailyMetric   `json:"daily"`
	TopProducts        []SellerProductMetric `json:"top_products"`
	// UnitsReturned and ReturnProducts cover returns of orders bought in the
	// window; ReturnProducts lists the most returned products first.
	UnitsReturned  int64                  `json:"units_returned"`
	ReturnProducts []SellerProductReturns `json:"return_products"`
	// CancelReasons says why orders placed in the window were cancelled before
	// payment, the most common first.
	CancelReasons []CancelReasonOrders `json:"cancel_reasons"`
}

const (
	TicketStatusOpen       = "open"
	TicketStatusInProgress = "in_progress"
	TicketStatusResolved   = "resolved"
	TicketStatusClosed     = "closed"
)

type SupportMessage struct {
	ID         ID     `json:"id"`
	AuthorID   ID     `json:"-"`
	AuthorRole string `json:"author_role"`
	// Body can be empty when the message is a photo.
	Body      string       `json:"body"`
	Photo     *ReviewPhoto `json:"photo,omitempty"`
	CreatedAt time.Time    `json:"created_at"`
}

type SupportTicket struct {
	ID         ID               `json:"id"`
	CustomerID ID               `json:"-"`
	Subject    string           `json:"subject"`
	Category   string           `json:"category"`
	Status     string           `json:"status"`
	Priority   string           `json:"priority"`
	Messages   []SupportMessage `json:"messages"`
	CreatedAt  time.Time        `json:"created_at"`
	UpdatedAt  time.Time        `json:"updated_at"`
}

type CreateSupportTicketRequest struct {
	Subject  string `json:"subject"`
	Category string `json:"category"`
	Message  string `json:"message"`
}

type SupportMessageRequest struct {
	Message string `json:"message"`
}

type SupportStatusRequest struct {
	Status   string `json:"status"`
	Priority string `json:"priority"`
}

const (
	RefundStatusPending                 = "pending"
	RefundStatusManualReview            = "manual_review"
	RefundStatusApprovedPendingProvider = "approved_pending_provider"
	RefundStatusProviderFailed          = "provider_failed"
	RefundStatusRejected                = "rejected"
	RefundStatusCompleted               = "completed"

	RefundProviderStatusPending        = "pending"
	RefundProviderStatusRequiresAction = "requires_action"
	RefundProviderStatusSucceeded      = "succeeded"
	RefundProviderStatusFailed         = "failed"
	RefundProviderStatusCanceled       = "canceled"
)

type RefundRequest struct {
	ID           ID       `json:"id"`
	OrderID      ID       `json:"order_id"`
	CustomerID   ID       `json:"-"`
	Reason       string   `json:"reason"`
	Status       string   `json:"status"`
	RiskScore    int      `json:"risk_score"`
	RiskSignals  []string `json:"risk_signals"`
	Resolution   string   `json:"resolution,omitempty"`
	AmountSatang int64    `json:"amount_satang"`
	// ItemsSatang is set for a partial refund: the value of the returned
	// items before discounts. Zero refunds the whole order.
	ItemsSatang int64 `json:"items_satang,omitempty"`
	// ByShop marks the refund of an order its shop cancelled: no admin approves
	// it, a worker sends it to the provider, and it says nothing about the customer.
	ByShop                bool       `json:"by_shop,omitempty"`
	Currency              string     `json:"currency"`
	PaymentProvider       string     `json:"payment_provider"`
	PaymentReference      string     `json:"payment_reference"`
	ProviderRefundID      string     `json:"provider_refund_id,omitempty"`
	ProviderStatus        string     `json:"provider_status,omitempty"`
	ProviderFailureReason string     `json:"provider_failure_reason,omitempty"`
	ProviderRequestedAt   *time.Time `json:"provider_requested_at,omitempty"`
	NextReconcileAt       *time.Time `json:"next_reconcile_at,omitempty"`
	ReconcileAttempts     int        `json:"-"`
	ReconcileLeaseUntil   *time.Time `json:"-"`
	ReconcileWorkerID     string     `json:"-"`
	LastReconcileError    string     `json:"-"`
	CompletedAt           *time.Time `json:"completed_at,omitempty"`
	CreatedAt             time.Time  `json:"created_at"`
	UpdatedAt             time.Time  `json:"updated_at"`
}

type CreateRefundRequest struct {
	Reason string `json:"reason"`
}

type ResolveRefundRequest struct {
	Status     string `json:"status"`
	Resolution string `json:"resolution"`
}
