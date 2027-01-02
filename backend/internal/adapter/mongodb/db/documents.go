package db

import (
	"fmt"
	"reflect"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// MongoDB documents live in the adapter so BSON field names and persistence-
// only data never leak into domain entities. The matching domain/document
// structs deliberately keep identical fields, which makes the mapping explicit
// and lossless while remaining simple Go conversions.

type userDocument struct {
	ID             model.ID  `bson:"_id,omitempty"`
	Name           string    `bson:"name"`
	Lastname       string    `bson:"lastname"`
	Age            int       `bson:"age"`
	Gender         string    `bson:"gender,omitempty"`
	Email          string    `bson:"email"`
	Password       string    `bson:"password"`
	Role           []string  `bson:"role"`
	Banned         bool      `bson:"banned"`
	Address        string    `bson:"address,omitempty"`
	ProfileImage   string    `bson:"profile_image,omitempty"`
	ShopName       string    `bson:"shop_name,omitempty"`
	ShopLocation   string    `bson:"shop_location,omitempty"`
	TaxPayerNumber string    `bson:"tax_payer_number,omitempty"`
	SellerStatus   string    `bson:"seller_status,omitempty"`
	CreatedAt      time.Time `bson:"created_at"`
	UpdatedAt      time.Time `bson:"updated_at"`

	PasswordChangedAt *time.Time           `bson:"password_changed_at,omitempty"`
	Addresses         []model.Address      `bson:"addresses,omitempty"`
	EmailVerified     bool                 `bson:"email_verified,omitempty"`
	EmailVerifiedAt   *time.Time           `bson:"email_verified_at,omitempty"`
	DeletedAt         *time.Time           `bson:"deleted_at,omitempty"`
	Consents          []model.Consent      `bson:"consents,omitempty"`
	EndedSessions     []model.EndedSession `bson:"ended_sessions,omitempty"`
	KnownDevices      []model.KnownDevice  `bson:"known_devices,omitempty"`
}

type accountCodeDocument struct {
	ID        model.ID  `bson:"_id,omitempty"`
	UserID    model.ID  `bson:"user_id"`
	Purpose   string    `bson:"purpose"`
	Email     string    `bson:"email,omitempty"`
	CodeHash  string    `bson:"code_hash"`
	Attempts  int       `bson:"attempts"`
	ExpiresAt time.Time `bson:"expires_at"`
	CreatedAt time.Time `bson:"created_at"`
}

// addressDocument is an embedded address-book entry. NeedsReview is derived
// from the stored fields on every read, so it is never persisted.
type addressDocument struct {
	ID            model.ID  `bson:"id"`
	RecipientName string    `bson:"recipient_name"`
	Phone         string    `bson:"phone"`
	Line1         string    `bson:"line1"`
	Line2         string    `bson:"line2,omitempty"`
	Subdistrict   string    `bson:"subdistrict,omitempty"`
	District      string    `bson:"district,omitempty"`
	Province      string    `bson:"province,omitempty"`
	PostalCode    string    `bson:"postal_code,omitempty"`
	IsDefault     bool      `bson:"is_default"`
	NeedsReview   bool      `bson:"-"`
	CreatedAt     time.Time `bson:"created_at"`
	UpdatedAt     time.Time `bson:"updated_at"`
}

// consentDocument is an embedded consent; the user record keeps one per
// purpose.
type consentDocument struct {
	Purpose   string    `bson:"purpose"`
	Version   string    `bson:"version"`
	Granted   bool      `bson:"granted"`
	UpdatedAt time.Time `bson:"updated_at"`
}

type shippingAddressDocument struct {
	AddressID     model.ID `bson:"address_id,omitempty"`
	RecipientName string   `bson:"recipient_name"`
	Phone         string   `bson:"phone,omitempty"`
	Line1         string   `bson:"line1"`
	Line2         string   `bson:"line2,omitempty"`
	Subdistrict   string   `bson:"subdistrict,omitempty"`
	District      string   `bson:"district,omitempty"`
	Province      string   `bson:"province,omitempty"`
	PostalCode    string   `bson:"postal_code,omitempty"`
}

type productDocument struct {
	ID               model.ID                     `bson:"_id,omitempty"`
	SellerID         model.ID                     `bson:"seller_id"`
	SellerName       string                       `bson:"seller_name"`
	Name             string                       `bson:"name"`
	Description      string                       `bson:"description"`
	Price            float64                      `bson:"price"`
	PriceSatang      int64                        `bson:"price_satang"`
	Stock            int                          `bson:"stock"`
	Category         string                       `bson:"category"`
	Images           []string                     `bson:"images"`
	Variants         []model.ProductVariant       `bson:"variants,omitempty"`
	Hidden           bool                         `bson:"hidden,omitempty"`
	PublishAt        *time.Time                   `bson:"publish_at,omitempty"`
	Unannounced      bool                         `bson:"unannounced,omitempty"`
	QuantityDiscount *model.QuantityDiscount      `bson:"quantity_discount,omitempty"`
	Specifications   []model.ProductSpecification `bson:"specifications,omitempty"`
	SizeTable        *model.SizeTable             `bson:"size_table,omitempty"`
	RatingAverage    float64                      `bson:"rating_average"`
	RatingCount      int64                        `bson:"rating_count"`
	WishlistCount    int64                        `bson:"wishlist_count"`
	UniqueViewCount  int64                        `bson:"unique_view_count"`
	SoldCount        int64                        `bson:"sold_count"`
	CreatedAt        time.Time                    `bson:"created_at"`
	UpdatedAt        time.Time                    `bson:"updated_at"`
	// FlashSale is computed when products are read, never stored.
	FlashSale *model.ProductFlashSale `bson:"-"`
}

type cartDocument struct {
	ID        model.ID         `bson:"_id,omitempty"`
	UserID    model.ID         `bson:"user_id"`
	Items     []model.CartItem `bson:"items"`
	UpdatedAt time.Time        `bson:"updated_at"`

	SavedItems []model.SavedCartItem `bson:"saved_items,omitempty"`
	Version    int64                 `bson:"version,omitempty"`
	Reminder   string                `bson:"reminder,omitempty"`
}

type checkoutRequestDocument struct {
	ID                  model.ID    `bson:"_id,omitempty"`
	UserID              model.ID    `bson:"user_id"`
	Key                 string      `bson:"key"`
	Fingerprint         string      `bson:"fingerprint"`
	OrderIDs            []model.ID  `bson:"order_ids"`
	OrderCount          int         `bson:"order_count"`
	TotalSatang         int64       `bson:"total_satang"`
	Cart                *model.Cart `bson:"cart,omitempty"`
	PaymentProvider     string      `bson:"payment_provider,omitempty"`
	PaymentReference    string      `bson:"payment_reference,omitempty"`
	PaymentClientSecret string      `bson:"payment_client_secret,omitempty"`
	PaymentStatus       string      `bson:"payment_status"`
	ExpiresAt           time.Time   `bson:"expires_at"`
	CreatedAt           time.Time   `bson:"created_at"`
	UpdatedAt           time.Time   `bson:"updated_at"`
}

type stockReservationDocument struct {
	ID          model.ID   `bson:"_id,omitempty"`
	CheckoutID  model.ID   `bson:"checkout_id"`
	UserID      model.ID   `bson:"user_id"`
	SellerID    model.ID   `bson:"seller_id"`
	ProductID   model.ID   `bson:"product_id"`
	ProductName string     `bson:"product_name"`
	VariantID   string     `bson:"variant_id"`
	Quantity    int        `bson:"quantity"`
	Status      string     `bson:"status"`
	Reason      string     `bson:"reason,omitempty"`
	ExpiresAt   time.Time  `bson:"expires_at"`
	PurgeAt     *time.Time `bson:"purge_at,omitempty"`
	CreatedAt   time.Time  `bson:"created_at"`
	UpdatedAt   time.Time  `bson:"updated_at"`
}

type inventoryMovementDocument struct {
	ID            model.ID  `bson:"_id,omitempty"`
	ReservationID model.ID  `bson:"reservation_id"`
	CheckoutID    model.ID  `bson:"checkout_id"`
	SellerID      model.ID  `bson:"seller_id"`
	ProductID     model.ID  `bson:"product_id"`
	ProductName   string    `bson:"product_name"`
	VariantID     string    `bson:"variant_id,omitempty"`
	Quantity      int       `bson:"quantity"`
	Delta         int       `bson:"delta"`
	Type          string    `bson:"type"`
	Reason        string    `bson:"reason"`
	CreatedAt     time.Time `bson:"created_at"`
}

type paymentWebhookEventDocument struct {
	ID         string    `bson:"_id"`
	Provider   string    `bson:"provider"`
	Kind       string    `bson:"kind"`
	Reference  string    `bson:"reference"`
	Status     string    `bson:"status"`
	ReceivedAt time.Time `bson:"received_at"`
	PurgeAt    time.Time `bson:"purge_at"`
}

type parcelEventDocument struct {
	Status string    `bson:"status"`
	At     time.Time `bson:"at"`
}

type orderDocument struct {
	ID                     model.ID                       `bson:"_id,omitempty"`
	CustomerID             model.ID                       `bson:"customer_id"`
	CustomerName           string                         `bson:"customer_name"`
	SellerID               model.ID                       `bson:"seller_id"`
	SellerName             string                         `bson:"seller_name"`
	Items                  []model.CartItem               `bson:"items"`
	SubtotalSatang         int64                          `bson:"subtotal_satang"`
	DiscountSatang         int64                          `bson:"discount_satang"`
	SellerDiscountSatang   int64                          `bson:"seller_discount_satang"`
	PlatformDiscountSatang int64                          `bson:"platform_discount_satang"`
	PointsDiscountSatang   int64                          `bson:"points_discount_satang,omitempty"`
	CouponCode             string                         `bson:"coupon_code,omitempty"`
	CouponApplications     []model.OrderCouponApplication `bson:"coupon_applications,omitempty"`
	Total                  float64                        `bson:"total"`
	TotalSatang            int64                          `bson:"total_satang"`
	Status                 string                         `bson:"status"`
	PaymentStatus          string                         `bson:"payment_status"`
	PaymentProvider        string                         `bson:"payment_provider,omitempty"`
	PaymentReference       string                         `bson:"payment_reference,omitempty"`
	DeliveryAddress        string                         `bson:"delivery_address"`
	ShippingAddress        *model.ShippingAddress         `bson:"shipping_address,omitempty"`
	CustomerNote           string                         `bson:"customer_note,omitempty"`
	ShippingMethod         string                         `bson:"shipping_method"`
	ShippingCostSatang     int64                          `bson:"shipping_cost_satang"`
	EstimatedDeliveryFrom  string                         `bson:"estimated_delivery_from,omitempty"`
	EstimatedDeliveryUntil string                         `bson:"estimated_delivery_until,omitempty"`
	ShipBy                 string                         `bson:"ship_by,omitempty"`
	ShipAlert              string                         `bson:"ship_alert,omitempty"`
	TrackingCarrier        string                         `bson:"tracking_carrier,omitempty"`
	TrackingNumber         string                         `bson:"tracking_number,omitempty"`
	ParcelEvents           []model.ParcelEvent            `bson:"parcel_events,omitempty"`
	PaidAt                 *time.Time                     `bson:"paid_at,omitempty"`
	ProcessingAt           *time.Time                     `bson:"processing_at,omitempty"`
	ShippedAt              *time.Time                     `bson:"shipped_at,omitempty"`
	DeliveredAt            *time.Time                     `bson:"delivered_at,omitempty"`
	CancelledAt            *time.Time                     `bson:"cancelled_at,omitempty"`
	CancelReason           string                         `bson:"cancel_reason,omitempty"`
	SplitFrom              model.ID                       `bson:"split_from,omitempty"`
	RefundedAt             *time.Time                     `bson:"refunded_at,omitempty"`
	RefundedSatang         int64                          `bson:"refunded_satang,omitempty"`
	RefundedItemsSatang    int64                          `bson:"refunded_items_satang,omitempty"`
	PointsDueAt            *time.Time                     `bson:"points_due_at,omitempty"`
	IdempotencyKey         string                         `bson:"idempotency_key"`
	Language               string                         `bson:"language,omitempty"`
	CreatedAt              time.Time                      `bson:"created_at"`
	UpdatedAt              time.Time                      `bson:"updated_at"`
}

type wishlistEntryDocument struct {
	ID        model.ID  `bson:"_id,omitempty"`
	UserID    model.ID  `bson:"user_id"`
	ProductID model.ID  `bson:"product_id"`
	CreatedAt time.Time `bson:"created_at"`
}

type flashSaleDocument struct {
	ID               model.ID   `bson:"_id,omitempty"`
	SellerID         model.ID   `bson:"seller_id"`
	ProductID        model.ID   `bson:"product_id"`
	ProductName      string     `bson:"product_name"`
	DiscountPercent  int        `bson:"discount_percent"`
	QuantityLimit    int        `bson:"quantity_limit"`
	RemainingUnits   int        `bson:"remaining_units"`
	PerCustomerLimit int        `bson:"per_customer_limit"`
	StartsAt         time.Time  `bson:"starts_at"`
	EndsAt           time.Time  `bson:"ends_at"`
	CancelledAt      *time.Time `bson:"cancelled_at,omitempty"`
	CreatedAt        time.Time  `bson:"created_at"`
	UpdatedAt        time.Time  `bson:"updated_at"`
}

type flashSaleClaimDocument struct {
	ID         model.ID  `bson:"_id,omitempty"`
	SaleID     model.ID  `bson:"sale_id"`
	UserID     model.ID  `bson:"user_id"`
	CheckoutID model.ID  `bson:"checkout_id"`
	Quantity   int       `bson:"quantity"`
	Status     string    `bson:"status"`
	CreatedAt  time.Time `bson:"created_at"`
	UpdatedAt  time.Time `bson:"updated_at"`
}

type productQuestionDocument struct {
	ID           model.ID   `bson:"_id,omitempty"`
	ProductID    model.ID   `bson:"product_id"`
	SellerID     model.ID   `bson:"seller_id"`
	CustomerID   model.ID   `bson:"customer_id"`
	CustomerName string     `bson:"customer_name"`
	Question     string     `bson:"question"`
	Answer       string     `bson:"answer,omitempty"`
	AnsweredAt   *time.Time `bson:"answered_at,omitempty"`
	CreatedAt    time.Time  `bson:"created_at"`
	UpdatedAt    time.Time  `bson:"updated_at"`
}

type conversationDocument struct {
	ID             model.ID  `bson:"_id,omitempty"`
	CustomerID     model.ID  `bson:"customer_id"`
	CustomerName   string    `bson:"customer_name"`
	SellerID       model.ID  `bson:"seller_id"`
	ShopName       string    `bson:"shop_name"`
	LastMessage    string    `bson:"last_message"`
	LastPhoto      bool      `bson:"last_photo,omitempty"`
	LastSenderSide string    `bson:"last_sender_side,omitempty"`
	LastMessageAt  time.Time `bson:"last_message_at"`
	CustomerUnread int       `bson:"customer_unread"`
	SellerUnread   int       `bson:"seller_unread"`
	BlockedBy      string    `bson:"blocked_by,omitempty"`
	CreatedAt      time.Time `bson:"created_at"`
	UpdatedAt      time.Time `bson:"updated_at"`
}

type chatMessageDocument struct {
	ID             model.ID           `bson:"_id,omitempty"`
	ConversationID model.ID           `bson:"conversation_id"`
	SenderID       model.ID           `bson:"sender_id"`
	SenderSide     string             `bson:"sender_side"`
	Body           string             `bson:"body"`
	ProductID      *model.ID          `bson:"product_id,omitempty"`
	Photo          *model.ReviewPhoto `bson:"photo,omitempty"`
	Automatic      bool               `bson:"automatic,omitempty"`
	Removed        bool               `bson:"removed,omitempty"`
	CreatedAt      time.Time          `bson:"created_at"`
}

type returnRequestDocument struct {
	ID                  model.ID            `bson:"_id,omitempty"`
	OrderID             model.ID            `bson:"order_id"`
	CustomerID          model.ID            `bson:"customer_id"`
	SellerID            model.ID            `bson:"seller_id"`
	ShopName            string              `bson:"shop_name"`
	CustomerName        string              `bson:"customer_name"`
	Kind                string              `bson:"kind"`
	Reason              string              `bson:"reason"`
	Note                string              `bson:"note,omitempty"`
	Photos              []model.ReviewPhoto `bson:"photos,omitempty"`
	Status              string              `bson:"status"`
	SellerNote          string              `bson:"seller_note,omitempty"`
	ReturnCarrier       string              `bson:"return_carrier,omitempty"`
	ReturnTracking      string              `bson:"return_tracking,omitempty"`
	ReplacementCarrier  string              `bson:"replacement_carrier,omitempty"`
	ReplacementTracking string              `bson:"replacement_tracking,omitempty"`
	RefundRequestID     *model.ID           `bson:"refund_request_id,omitempty"`
	OrderTotalSatang    int64               `bson:"order_total_satang"`
	Items               []model.ReturnItem  `bson:"items,omitempty"`
	Partial             bool                `bson:"partial,omitempty"`
	RefundSatang        int64               `bson:"refund_satang,omitempty"`
	CreatedAt           time.Time           `bson:"created_at"`
	UpdatedAt           time.Time           `bson:"updated_at"`
	ResolvedAt          *time.Time          `bson:"resolved_at,omitempty"`
	RestockedAt         *time.Time          `bson:"restocked_at,omitempty"`
}

type contentReportDocument struct {
	ID         model.ID   `bson:"_id,omitempty"`
	TargetType string     `bson:"target_type"`
	TargetID   model.ID   `bson:"target_id"`
	ProductID  model.ID   `bson:"product_id"`
	ReporterID model.ID   `bson:"reporter_id"`
	Reason     string     `bson:"reason"`
	Note       string     `bson:"note"`
	Status     string     `bson:"status"`
	CreatedAt  time.Time  `bson:"created_at"`
	ResolvedAt *time.Time `bson:"resolved_at,omitempty"`
	ResolvedBy model.ID   `bson:"resolved_by,omitempty"`
}

type restockAlertDocument struct {
	ID           model.ID   `bson:"_id,omitempty"`
	UserID       model.ID   `bson:"user_id"`
	ProductID    model.ID   `bson:"product_id"`
	SellerID     model.ID   `bson:"seller_id"`
	Status       string     `bson:"status"`
	SubscribedAt time.Time  `bson:"subscribed_at"`
	NotifiedAt   *time.Time `bson:"notified_at,omitempty"`
}

type recentlyViewedEntryDocument struct {
	ID        model.ID  `bson:"_id,omitempty"`
	UserID    model.ID  `bson:"user_id"`
	ProductID model.ID  `bson:"product_id"`
	ViewCount int64     `bson:"view_count"`
	CreatedAt time.Time `bson:"created_at"`
	UpdatedAt time.Time `bson:"updated_at"`
}

type reviewDocument struct {
	ID               model.ID            `bson:"_id,omitempty"`
	ProductID        model.ID            `bson:"product_id"`
	CustomerID       model.ID            `bson:"customer_id"`
	CustomerName     string              `bson:"customer_name"`
	Rating           int                 `bson:"rating"`
	Title            string              `bson:"title"`
	Body             string              `bson:"body"`
	VerifiedPurchase bool                `bson:"verified_purchase"`
	Photos           []model.ReviewPhoto `bson:"photos"`
	SellerID         model.ID            `bson:"seller_id,omitempty"`
	SellerReply      string              `bson:"seller_reply,omitempty"`
	SellerRepliedAt  *time.Time          `bson:"seller_replied_at,omitempty"`
	HelpfulCount     int64               `bson:"helpful_count"`
	CreatedAt        time.Time           `bson:"created_at"`
	UpdatedAt        time.Time           `bson:"updated_at"`
}

type reviewVoteDocument struct {
	ID        model.ID  `bson:"_id,omitempty"`
	ReviewID  model.ID  `bson:"review_id"`
	ProductID model.ID  `bson:"product_id"`
	UserID    model.ID  `bson:"user_id"`
	CreatedAt time.Time `bson:"created_at"`
}

type reviewPhotoDocument struct {
	URL          string `bson:"url"`
	ThumbnailURL string `bson:"thumbnail_url"`
}

type couponDocument struct {
	ID                   model.ID   `bson:"_id,omitempty"`
	Code                 string     `bson:"code"`
	Description          string     `bson:"description"`
	OwnerType            string     `bson:"owner_type"`
	OwnerID              *model.ID  `bson:"owner_id,omitempty"`
	CreatedByID          *model.ID  `bson:"created_by_id,omitempty"`
	CreatedByRole        string     `bson:"created_by_role"`
	CouponType           string     `bson:"coupon_type"`
	ScopeType            string     `bson:"scope_type"`
	ProductIDs           []model.ID `bson:"product_ids,omitempty"`
	FundedBy             string     `bson:"funded_by"`
	StackingGroup        string     `bson:"stacking_group"`
	Status               string     `bson:"status"`
	Visibility           string     `bson:"visibility"`
	DiscountType         string     `bson:"discount_type"`
	DiscountValue        int64      `bson:"discount_value"`
	MaxDiscountSatang    int64      `bson:"max_discount_satang"`
	MinSpendSatang       int64      `bson:"min_spend_satang"`
	MaxUses              int64      `bson:"max_uses"`
	UsedCount            int64      `bson:"used_count"`
	ReservedCount        int64      `bson:"reserved_count"`
	PerUserLimit         int64      `bson:"per_user_limit"`
	BudgetSatang         int64      `bson:"budget_satang"`
	ReservedBudgetSatang int64      `bson:"reserved_budget_satang"`
	RedeemedBudgetSatang int64      `bson:"redeemed_budget_satang"`
	Active               bool       `bson:"active"`
	StartsAt             time.Time  `bson:"starts_at"`
	EndsAt               time.Time  `bson:"ends_at"`
	CreatedAt            time.Time  `bson:"created_at"`
	UpdatedAt            time.Time  `bson:"updated_at"`
}

type couponRedemptionDocument struct {
	ID             model.ID   `bson:"_id,omitempty"`
	CouponID       model.ID   `bson:"coupon_id"`
	UserID         model.ID   `bson:"user_id"`
	CheckoutKey    string     `bson:"checkout_key"`
	DiscountSatang int64      `bson:"discount_satang"`
	Status         string     `bson:"status"`
	ReservedAt     time.Time  `bson:"reserved_at"`
	RedeemedAt     *time.Time `bson:"redeemed_at,omitempty"`
	ReleasedAt     *time.Time `bson:"released_at,omitempty"`
	CreatedAt      time.Time  `bson:"created_at"`
	UpdatedAt      time.Time  `bson:"updated_at"`
}

type appNotificationDocument struct {
	ID              model.ID          `bson:"_id,omitempty"`
	UserID          model.ID          `bson:"user_id"`
	Type            string            `bson:"type"`
	Title           string            `bson:"title"`
	Body            string            `bson:"body"`
	Data            map[string]string `bson:"data"`
	DedupeKey       string            `bson:"dedupe_key,omitempty"`
	ReadAt          *time.Time        `bson:"read_at,omitempty"`
	CreatedAt       time.Time         `bson:"created_at"`
	PushState       string            `bson:"push_state,omitempty"`
	PushAttempts    int               `bson:"push_attempts,omitempty"`
	PushAvailableAt *time.Time        `bson:"push_available_at,omitempty"`

	EmailState       string     `bson:"email_state,omitempty"`
	EmailAttempts    int        `bson:"email_attempts,omitempty"`
	EmailAvailableAt *time.Time `bson:"email_available_at,omitempty"`
	EmailTo          string     `bson:"email_to,omitempty"`
}

type sellerLedgerEntryDocument struct {
	ID               model.ID  `bson:"_id,omitempty"`
	SellerID         model.ID  `bson:"seller_id"`
	Kind             string    `bson:"kind"`
	OrderID          model.ID  `bson:"order_id,omitempty"`
	PayoutID         model.ID  `bson:"payout_id,omitempty"`
	Reference        string    `bson:"reference,omitempty"`
	ItemsSatang      int64     `bson:"items_satang"`
	CommissionSatang int64     `bson:"commission_satang"`
	ShippingSatang   int64     `bson:"shipping_satang"`
	NetSatang        int64     `bson:"net_satang"`
	AvailableAt      time.Time `bson:"available_at"`
	CreatedAt        time.Time `bson:"created_at"`
}

type sellerPayoutDocument struct {
	ID             model.ID  `bson:"_id,omitempty"`
	SellerID       model.ID  `bson:"seller_id"`
	SellerName     string    `bson:"seller_name"`
	AmountSatang   int64     `bson:"amount_satang"`
	Reference      string    `bson:"reference"`
	Note           string    `bson:"note,omitempty"`
	CreatedBy      model.ID  `bson:"created_by"`
	CreatedByEmail string    `bson:"created_by_email"`
	CreatedAt      time.Time `bson:"created_at"`
}

type payoutAccountDocument struct {
	SellerID      model.ID  `bson:"seller_id"`
	BankName      string    `bson:"bank_name"`
	AccountName   string    `bson:"account_name"`
	AccountNumber string    `bson:"account_number"`
	UpdatedAt     time.Time `bson:"updated_at"`
}

type pushTokenDocument struct {
	ID        model.ID  `bson:"_id,omitempty"`
	UserID    model.ID  `bson:"user_id"`
	Token     string    `bson:"token"`
	Platform  string    `bson:"platform"`
	Kind      string    `bson:"kind,omitempty"`
	CreatedAt time.Time `bson:"created_at"`
	UpdatedAt time.Time `bson:"updated_at"`
	SessionID model.ID  `bson:"session_id,omitempty"`
}

type notificationOutboxEventDocument struct {
	ID          model.ID          `bson:"_id,omitempty"`
	EventKey    string            `bson:"event_key"`
	SellerID    model.ID          `bson:"seller_id"`
	Type        string            `bson:"type"`
	Title       string            `bson:"title"`
	Body        string            `bson:"body"`
	Data        map[string]string `bson:"data"`
	Status      string            `bson:"status"`
	Attempts    int               `bson:"attempts"`
	AvailableAt time.Time         `bson:"available_at"`
	LeaseUntil  *time.Time        `bson:"lease_until,omitempty"`
	WorkerID    string            `bson:"worker_id,omitempty"`
	LastError   string            `bson:"last_error,omitempty"`
	CreatedAt   time.Time         `bson:"created_at"`
	UpdatedAt   time.Time         `bson:"updated_at"`
}

type supportMessageDocument struct {
	ID         model.ID           `bson:"id"`
	AuthorID   model.ID           `bson:"author_id"`
	AuthorRole string             `bson:"author_role"`
	Body       string             `bson:"body"`
	Photo      *model.ReviewPhoto `bson:"photo,omitempty"`
	CreatedAt  time.Time          `bson:"created_at"`
}

type supportTicketDocument struct {
	ID         model.ID               `bson:"_id,omitempty"`
	CustomerID model.ID               `bson:"customer_id"`
	Subject    string                 `bson:"subject"`
	Category   string                 `bson:"category"`
	Status     string                 `bson:"status"`
	Priority   string                 `bson:"priority"`
	Messages   []model.SupportMessage `bson:"messages"`
	CreatedAt  time.Time              `bson:"created_at"`
	UpdatedAt  time.Time              `bson:"updated_at"`
}

type refundRequestDocument struct {
	ID                    model.ID   `bson:"_id,omitempty"`
	OrderID               model.ID   `bson:"order_id"`
	CustomerID            model.ID   `bson:"customer_id"`
	Reason                string     `bson:"reason"`
	Status                string     `bson:"status"`
	RiskScore             int        `bson:"risk_score"`
	RiskSignals           []string   `bson:"risk_signals"`
	Resolution            string     `bson:"resolution,omitempty"`
	AmountSatang          int64      `bson:"amount_satang"`
	ItemsSatang           int64      `bson:"items_satang,omitempty"`
	ByShop                bool       `bson:"by_shop,omitempty"`
	Currency              string     `bson:"currency"`
	PaymentProvider       string     `bson:"payment_provider"`
	PaymentReference      string     `bson:"payment_reference"`
	ProviderRefundID      string     `bson:"provider_refund_id,omitempty"`
	ProviderStatus        string     `bson:"provider_status,omitempty"`
	ProviderFailureReason string     `bson:"provider_failure_reason,omitempty"`
	ProviderRequestedAt   *time.Time `bson:"provider_requested_at,omitempty"`
	NextReconcileAt       *time.Time `bson:"next_reconcile_at,omitempty"`
	ReconcileAttempts     int        `bson:"reconcile_attempts,omitempty"`
	ReconcileLeaseUntil   *time.Time `bson:"reconcile_lease_until,omitempty"`
	ReconcileWorkerID     string     `bson:"reconcile_worker_id,omitempty"`
	LastReconcileError    string     `bson:"last_reconcile_error,omitempty"`
	CompletedAt           *time.Time `bson:"completed_at,omitempty"`
	CreatedAt             time.Time  `bson:"created_at"`
	UpdatedAt             time.Time  `bson:"updated_at"`
}

type refreshTokenDocument struct {
	ID        model.ID  `bson:"_id,omitempty"`
	UserID    model.ID  `bson:"user_id"`
	TokenHash string    `bson:"token_hash"`
	ExpiresAt time.Time `bson:"expires_at"`
	Revoked   bool      `bson:"revoked"`
	CreatedAt time.Time `bson:"created_at"`

	SessionID  model.ID  `bson:"session_id,omitempty"`
	Device     string    `bson:"device,omitempty"`
	SignedInAt time.Time `bson:"signed_in_at,omitempty"`
}

type sellerProfileDocument struct {
	ID                    model.ID  `bson:"_id,omitempty"`
	SellerID              model.ID  `bson:"seller_id"`
	Slug                  string    `bson:"slug"`
	ShopName              string    `bson:"shop_name"`
	LogoURL               string    `bson:"logo_url,omitempty"`
	BannerURL             string    `bson:"banner_url,omitempty"`
	Description           string    `bson:"description,omitempty"`
	Location              string    `bson:"location,omitempty"`
	ShippingPolicy        string    `bson:"shipping_policy,omitempty"`
	ReturnPolicy          string    `bson:"return_policy,omitempty"`
	ShippingFeeSatang     int64     `bson:"shipping_fee_satang,omitempty"`
	FreeShippingMinSatang int64     `bson:"free_shipping_min_satang,omitempty"`
	PackingDays           int       `bson:"packing_days,omitempty"`
	DeliveryMinDays       int       `bson:"delivery_min_days,omitempty"`
	DeliveryMaxDays       int       `bson:"delivery_max_days,omitempty"`
	ClosedWeekdays        []int     `bson:"closed_weekdays,omitempty"`
	ClosedDates           []string  `bson:"closed_dates,omitempty"`
	HolidayUntil          string    `bson:"holiday_until,omitempty"`
	HolidayMessage        string    `bson:"holiday_message,omitempty"`
	Status                string    `bson:"status"`
	Verified              bool      `bson:"verified"`
	Preferred             bool      `bson:"preferred"`
	FollowerCount         int64     `bson:"follower_count"`
	JoinedAt              time.Time `bson:"joined_at"`
	CreatedAt             time.Time `bson:"created_at"`
	UpdatedAt             time.Time `bson:"updated_at"`
}

type sellerFollowDocument struct {
	ID                   model.ID  `bson:"_id,omitempty"`
	UserID               model.ID  `bson:"user_id"`
	SellerID             model.ID  `bson:"seller_id"`
	NotificationsEnabled bool      `bson:"notifications_enabled"`
	CreatedAt            time.Time `bson:"created_at"`
	UpdatedAt            time.Time `bson:"updated_at"`
}

type sellerFollowRewardDocument struct {
	ID        model.ID  `bson:"_id,omitempty"`
	UserID    model.ID  `bson:"user_id"`
	SellerID  model.ID  `bson:"seller_id"`
	CouponID  model.ID  `bson:"coupon_id"`
	Code      string    `bson:"code"`
	CreatedAt time.Time `bson:"created_at"`
}

type adminOrderRowDocument struct {
	ID                     model.ID                       `bson:"_id"`
	CustomerID             model.ID                       `bson:"customer_id"`
	CustomerName           string                         `bson:"customer_name"`
	SellerID               model.ID                       `bson:"seller_id"`
	SellerName             string                         `bson:"seller_name"`
	ItemCount              int64                          `bson:"item_count"`
	SubtotalSatang         int64                          `bson:"subtotal_satang"`
	DiscountSatang         int64                          `bson:"discount_satang"`
	SellerDiscountSatang   int64                          `bson:"seller_discount_satang"`
	PlatformDiscountSatang int64                          `bson:"platform_discount_satang"`
	CouponApplications     []model.OrderCouponApplication `bson:"coupon_applications"`
	TotalSatang            int64                          `bson:"total_satang"`
	Status                 string                         `bson:"status"`
	PaymentStatus          string                         `bson:"payment_status"`
	PaymentProvider        string                         `bson:"payment_provider"`
	PaymentReference       string                         `bson:"payment_reference"`
	DeliveryAddress        string                         `bson:"delivery_address"`
	ShippingMethod         string                         `bson:"shipping_method"`
	ShippingCostSatang     int64                          `bson:"shipping_cost_satang"`
	TrackingCarrier        string                         `bson:"tracking_carrier"`
	TrackingNumber         string                         `bson:"tracking_number"`
	ShippedAt              *time.Time                     `bson:"shipped_at"`
	DeliveredAt            *time.Time                     `bson:"delivered_at"`
	CreatedAt              time.Time                      `bson:"created_at"`
	UpdatedAt              time.Time                      `bson:"updated_at"`
}

type adminCouponRedemptionDocument struct {
	ID             model.ID   `bson:"_id"`
	UserID         model.ID   `bson:"user_id"`
	UserName       string     `bson:"user_name"`
	UserEmail      string     `bson:"user_email"`
	CheckoutKey    string     `bson:"checkout_key"`
	DiscountSatang int64      `bson:"discount_satang"`
	Status         string     `bson:"status"`
	ReservedAt     time.Time  `bson:"reserved_at"`
	RedeemedAt     *time.Time `bson:"redeemed_at"`
	ReleasedAt     *time.Time `bson:"released_at"`
	CreatedAt      time.Time  `bson:"created_at"`
}

type adminAuditLogDocument struct {
	ID         model.ID          `bson:"_id,omitempty"`
	ActorID    model.ID          `bson:"actor_id"`
	ActorEmail string            `bson:"actor_email"`
	RequestID  string            `bson:"request_id,omitempty"`
	TraceID    string            `bson:"trace_id,omitempty"`
	Action     string            `bson:"action"`
	TargetType string            `bson:"target_type"`
	TargetID   model.ID          `bson:"target_id"`
	Metadata   map[string]string `bson:"metadata,omitempty"`
	CreatedAt  time.Time         `bson:"created_at"`
}

func registerDocumentCodecs(registry *bson.Registry) {
	registerDocumentCodec(registry, func(value model.User) userDocument { return userDocument(value) }, func(value userDocument) model.User { return model.User(value) })
	registerDocumentCodec(registry, func(value model.Address) addressDocument { return addressDocument(value) }, func(value addressDocument) model.Address {
		address := model.Address(value)
		address.NeedsReview = !address.Complete()
		return address
	})
	registerDocumentCodec(registry, func(value model.Consent) consentDocument { return consentDocument(value) }, func(value consentDocument) model.Consent { return model.Consent(value) })
	registerDocumentCodec(registry, func(value model.AccountCode) accountCodeDocument { return accountCodeDocument(value) }, func(value accountCodeDocument) model.AccountCode { return model.AccountCode(value) })
	registerDocumentCodec(registry, func(value model.ShippingAddress) shippingAddressDocument {
		return shippingAddressDocument(value)
	}, func(value shippingAddressDocument) model.ShippingAddress {
		return model.ShippingAddress(value)
	})
	registerDocumentCodec(registry, func(value model.Product) productDocument { return productDocument(value) }, func(value productDocument) model.Product { return model.Product(value) })
	registerDocumentCodec(registry, func(value model.Cart) cartDocument { return cartDocument(value) }, func(value cartDocument) model.Cart { return model.Cart(value) })
	registerDocumentCodec(registry, func(value model.CheckoutRequest) checkoutRequestDocument { return checkoutRequestDocument(value) }, func(value checkoutRequestDocument) model.CheckoutRequest { return model.CheckoutRequest(value) })
	registerDocumentCodec(registry, func(value model.StockReservation) stockReservationDocument { return stockReservationDocument(value) }, func(value stockReservationDocument) model.StockReservation { return model.StockReservation(value) })
	registerDocumentCodec(registry, func(value model.InventoryMovement) inventoryMovementDocument {
		return inventoryMovementDocument(value)
	}, func(value inventoryMovementDocument) model.InventoryMovement {
		return model.InventoryMovement(value)
	})
	registerDocumentCodec(registry, func(value model.PaymentWebhookEvent) paymentWebhookEventDocument {
		return paymentWebhookEventDocument(value)
	}, func(value paymentWebhookEventDocument) model.PaymentWebhookEvent {
		return model.PaymentWebhookEvent(value)
	})
	registerDocumentCodec(registry, func(value model.ParcelEvent) parcelEventDocument { return parcelEventDocument(value) }, func(value parcelEventDocument) model.ParcelEvent { return model.ParcelEvent(value) })
	registerDocumentCodec(registry, func(value model.Order) orderDocument { return orderDocument(value) }, func(value orderDocument) model.Order {
		order := model.Order(value)
		order.CouponApplications = nonNilCouponApplications(order.CouponApplications)
		return order
	})
	registerDocumentCodec(registry, func(value model.WishlistEntry) wishlistEntryDocument { return wishlistEntryDocument(value) }, func(value wishlistEntryDocument) model.WishlistEntry { return model.WishlistEntry(value) })
	registerDocumentCodec(registry, func(value model.ContentReport) contentReportDocument { return contentReportDocument(value) }, func(value contentReportDocument) model.ContentReport { return model.ContentReport(value) })
	registerDocumentCodec(registry, func(value model.ProductQuestion) productQuestionDocument { return productQuestionDocument(value) }, func(value productQuestionDocument) model.ProductQuestion { return model.ProductQuestion(value) })
	registerDocumentCodec(registry, func(value model.ReturnRequest) returnRequestDocument { return returnRequestDocument(value) }, func(value returnRequestDocument) model.ReturnRequest { return model.ReturnRequest(value) })
	registerDocumentCodec(registry, func(value model.Conversation) conversationDocument { return conversationDocument(value) }, func(value conversationDocument) model.Conversation { return model.Conversation(value) })
	registerDocumentCodec(registry, func(value model.ChatMessage) chatMessageDocument { return chatMessageDocument(value) }, func(value chatMessageDocument) model.ChatMessage { return model.ChatMessage(value) })
	registerDocumentCodec(registry, func(value model.FlashSale) flashSaleDocument { return flashSaleDocument(value) }, func(value flashSaleDocument) model.FlashSale { return model.FlashSale(value) })
	registerDocumentCodec(registry, func(value model.FlashSaleClaim) flashSaleClaimDocument {
		return flashSaleClaimDocument(value)
	}, func(value flashSaleClaimDocument) model.FlashSaleClaim {
		return model.FlashSaleClaim(value)
	})
	registerDocumentCodec(registry, func(value model.RestockAlert) restockAlertDocument { return restockAlertDocument(value) }, func(value restockAlertDocument) model.RestockAlert { return model.RestockAlert(value) })
	registerDocumentCodec(registry, func(value model.RecentlyViewedEntry) recentlyViewedEntryDocument {
		return recentlyViewedEntryDocument(value)
	}, func(value recentlyViewedEntryDocument) model.RecentlyViewedEntry {
		return model.RecentlyViewedEntry(value)
	})
	registerDocumentCodec(registry, func(value model.Review) reviewDocument { return reviewDocument(value) }, func(value reviewDocument) model.Review {
		review := model.Review(value)
		if review.Photos == nil {
			review.Photos = []model.ReviewPhoto{}
		}
		return review
	})
	registerDocumentCodec(registry, func(value model.ReviewVote) reviewVoteDocument { return reviewVoteDocument(value) }, func(value reviewVoteDocument) model.ReviewVote { return model.ReviewVote(value) })
	registerDocumentCodec(registry, func(value model.ReviewPhoto) reviewPhotoDocument { return reviewPhotoDocument(value) }, func(value reviewPhotoDocument) model.ReviewPhoto { return model.ReviewPhoto(value) })
	registerDocumentCodec(registry, func(value model.Coupon) couponDocument { return couponDocument(value) }, func(value couponDocument) model.Coupon { return model.Coupon(value) })
	registerDocumentCodec(registry, func(value model.CouponRedemption) couponRedemptionDocument { return couponRedemptionDocument(value) }, func(value couponRedemptionDocument) model.CouponRedemption { return model.CouponRedemption(value) })
	registerDocumentCodec(registry, func(value model.SellerLedgerEntry) sellerLedgerEntryDocument {
		return sellerLedgerEntryDocument(value)
	}, func(value sellerLedgerEntryDocument) model.SellerLedgerEntry { return model.SellerLedgerEntry(value) })
	registerDocumentCodec(registry, func(value model.SellerPayout) sellerPayoutDocument { return sellerPayoutDocument(value) }, func(value sellerPayoutDocument) model.SellerPayout { return model.SellerPayout(value) })
	registerDocumentCodec(registry, func(value model.PayoutAccount) payoutAccountDocument { return payoutAccountDocument(value) }, func(value payoutAccountDocument) model.PayoutAccount { return model.PayoutAccount(value) })
	registerDocumentCodec(registry, func(value model.PushToken) pushTokenDocument { return pushTokenDocument(value) }, func(value pushTokenDocument) model.PushToken { return model.PushToken(value) })
	registerDocumentCodec(registry, func(value model.AppNotification) appNotificationDocument { return appNotificationDocument(value) }, func(value appNotificationDocument) model.AppNotification { return model.AppNotification(value) })
	registerDocumentCodec(registry, func(value model.NotificationOutboxEvent) notificationOutboxEventDocument {
		return notificationOutboxEventDocument(value)
	}, func(value notificationOutboxEventDocument) model.NotificationOutboxEvent {
		return model.NotificationOutboxEvent(value)
	})
	registerDocumentCodec(registry, func(value model.SupportMessage) supportMessageDocument { return supportMessageDocument(value) }, func(value supportMessageDocument) model.SupportMessage { return model.SupportMessage(value) })
	registerDocumentCodec(registry, func(value model.SupportTicket) supportTicketDocument { return supportTicketDocument(value) }, func(value supportTicketDocument) model.SupportTicket { return model.SupportTicket(value) })
	registerDocumentCodec(registry, func(value model.RefundRequest) refundRequestDocument { return refundRequestDocument(value) }, func(value refundRequestDocument) model.RefundRequest { return model.RefundRequest(value) })
	registerDocumentCodec(registry, func(value model.RefreshToken) refreshTokenDocument { return refreshTokenDocument(value) }, func(value refreshTokenDocument) model.RefreshToken { return model.RefreshToken(value) })
	registerDocumentCodec(registry, func(value model.SellerProfile) sellerProfileDocument { return sellerProfileDocument(value) }, func(value sellerProfileDocument) model.SellerProfile {
		return model.SellerProfile(value).WithCurrentHoliday(time.Now())
	})
	registerDocumentCodec(registry, func(value model.SellerFollow) sellerFollowDocument { return sellerFollowDocument(value) }, func(value sellerFollowDocument) model.SellerFollow { return model.SellerFollow(value) })
	registerDocumentCodec(registry, func(value model.SellerFollowReward) sellerFollowRewardDocument {
		return sellerFollowRewardDocument(value)
	}, func(value sellerFollowRewardDocument) model.SellerFollowReward {
		return model.SellerFollowReward(value)
	})
	registerDocumentCodec(registry, func(value model.AdminOrderRow) adminOrderRowDocument { return adminOrderRowDocument(value) }, func(value adminOrderRowDocument) model.AdminOrderRow {
		row := model.AdminOrderRow(value)
		row.CouponApplications = nonNilCouponApplications(row.CouponApplications)
		return row
	})
	registerDocumentCodec(registry, func(value model.AdminCouponRedemption) adminCouponRedemptionDocument {
		return adminCouponRedemptionDocument(value)
	}, func(value adminCouponRedemptionDocument) model.AdminCouponRedemption {
		return model.AdminCouponRedemption(value)
	})
	registerDocumentCodec(registry, func(value model.AdminAuditLog) adminAuditLogDocument { return adminAuditLogDocument(value) }, func(value adminAuditLogDocument) model.AdminAuditLog { return model.AdminAuditLog(value) })
}

// nonNilCouponApplications keeps the API's coupon_applications an array.
// Orders without coupons store no field (omitempty), which decodes to nil
// and would otherwise be served as JSON null.
func nonNilCouponApplications(applications []model.OrderCouponApplication) []model.OrderCouponApplication {
	if applications == nil {
		return []model.OrderCouponApplication{}
	}
	return applications
}

func registerDocumentCodec[Domain, Document any](
	registry *bson.Registry,
	toDocument func(Domain) Document,
	toDomain func(Document) Domain,
) {
	domainType := reflect.TypeOf((*Domain)(nil)).Elem()
	documentType := reflect.TypeOf((*Document)(nil)).Elem()

	registry.RegisterTypeEncoder(domainType, bson.ValueEncoderFunc(func(
		context bson.EncodeContext,
		writer bson.ValueWriter,
		value reflect.Value,
	) error {
		encoder, err := context.LookupEncoder(documentType)
		if err != nil {
			return fmt.Errorf("lookup %s document encoder: %w", domainType, err)
		}
		return encoder.EncodeValue(context, writer, reflect.ValueOf(toDocument(value.Interface().(Domain))))
	}))

	registry.RegisterTypeDecoder(domainType, bson.ValueDecoderFunc(func(
		context bson.DecodeContext,
		reader bson.ValueReader,
		value reflect.Value,
	) error {
		document := reflect.New(documentType).Elem()
		decoder, err := context.LookupDecoder(documentType)
		if err != nil {
			return fmt.Errorf("lookup %s document decoder: %w", domainType, err)
		}
		if err := decoder.DecodeValue(context, reader, document); err != nil {
			return err
		}
		value.Set(reflect.ValueOf(toDomain(document.Interface().(Document))))
		return nil
	}))
}
