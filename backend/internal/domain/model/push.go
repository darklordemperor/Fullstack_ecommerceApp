package model

import (
	"strings"
	"time"
)

// Push platforms a device token can belong to.
const (
	PushPlatformAndroid = "android"
	PushPlatformIOS     = "ios"
	PushPlatformWeb     = "web"
	PushTokenMaxLength  = 4096
	// MaxPushTokensPerUser is how many devices per account receive pushes and
	// are kept; older registrations are dropped.
	MaxPushTokensPerUser = 20
)

// What a registered push identifier is: an FCM registration token (apps
// before firebase_messaging 17) or a Firebase Installation ID, which newer
// apps register and FCM HTTP v1 targets with "fid".
const (
	PushKindToken = "token"
	PushKindFID   = "fid"
)

// Push delivery states of a notification. A notification stored before
// push delivery existed has no state and is never pushed.
const (
	PushStatePending = "pending"
	PushStateSent    = "sent"
	PushStateSkipped = "skipped"
	PushStateFailed  = "failed"
)

// Push categories a customer can turn off.
const (
	PushCategoryOrders      = "orders"
	PushCategoryStockAlerts = "stock_alerts"
	PushCategoryQuestions   = "questions"
	PushCategoryShops       = "shops"
	// Price cuts and flash sales on wishlisted products.
	PushCategoryWishlistDeals   = "wishlist_deals"
	PushCategoryReviewReminders = "review_reminders"
	PushCategoryCartReminders   = "cart_reminders"
	PushCategoryExpiryReminders = "expiry_reminders"
)

// PushToken is one device registered for push notifications. A token
// belongs to the account that registered it last.
type PushToken struct {
	ID       ID     `json:"-"`
	UserID   ID     `json:"-"`
	Token    string `json:"-"`
	Platform string `json:"platform"`
	// Kind is PushKindToken or PushKindFID; stored tokens from before it
	// existed are registration tokens.
	Kind      string    `json:"kind"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
	// SessionID is the sign-in that registered the device; pushes stop when
	// it is signed out.
	SessionID ID `json:"-"`
}

// PushTokenRequest is PUT /users/me/push-tokens.
type PushTokenRequest struct {
	Token    string `json:"token"`
	Platform string `json:"platform"`
	// Kind is "token" (the default, for older apps) or "fid".
	Kind string `json:"kind"`
	// SessionID comes from the access token.
	SessionID ID `json:"-"`
}

// NormalizedKind is the request's kind, a registration token when omitted.
func (r PushTokenRequest) NormalizedKind() string {
	if r.Kind == "" {
		return PushKindToken
	}
	return r.Kind
}

// Valid reports a non-empty token of reasonable length from a known platform.
func (r PushTokenRequest) Valid() bool {
	token := strings.TrimSpace(r.Token)
	switch r.Platform {
	case PushPlatformAndroid, PushPlatformIOS, PushPlatformWeb:
	default:
		return false
	}
	switch r.NormalizedKind() {
	case PushKindToken, PushKindFID:
	default:
		return false
	}
	return token != "" && len(token) <= PushTokenMaxLength
}

// NotificationPreferences says which categories a customer wants pushed, and
// whether orders are also mailed.
// The in-app inbox always receives every notification.
type NotificationPreferences struct {
	Orders        bool `json:"orders"`
	StockAlerts   bool `json:"stock_alerts"`
	Questions     bool `json:"questions"`
	Shops         bool `json:"shops"`
	WishlistDeals bool `json:"wishlist_deals"`
	// OrderEmails is about emails, not pushes: paid, shipped, delivered and
	// refunded orders.
	OrderEmails bool `json:"order_emails"`
	// ReviewReminders is about the notification itself: off, none is written.
	ReviewReminders bool `json:"review_reminders"`
	// ShopNews is about the notification itself, too.
	ShopNews bool `json:"shop_news"`
	// CartReminders is about the notification itself, too.
	CartReminders bool `json:"cart_reminders"`
	// ExpiryReminders is about the notification itself, too: points and saved
	// vouchers about to expire.
	ExpiryReminders bool `json:"expiry_reminders"`
}

// DefaultNotificationPreferences pushes every category and mails orders.
func DefaultNotificationPreferences() NotificationPreferences {
	return NotificationPreferences{
		Orders: true, StockAlerts: true, Questions: true, Shops: true, WishlistDeals: true, OrderEmails: true,
		ReviewReminders: true, ShopNews: true, CartReminders: true, ExpiryReminders: true,
	}
}

// PushCategory maps a notification type to the category that controls its
// push; empty means the type is never pushed.
func PushCategory(notificationType string) string {
	switch notificationType {
	case NotificationTypePayment, NotificationTypeShipment, NotificationTypeRefund, NotificationTypeSupport,
		NotificationTypeReturn, NotificationTypeAddressChanged, NotificationTypeOrderReceived,
		NotificationTypeShipDue, NotificationTypeOrderLate, NotificationTypeOrderCancelled:
		return PushCategoryOrders
	case NotificationTypeBackInStock, NotificationTypeLowStock:
		return PushCategoryStockAlerts
	// Chat messages share the questions switch: both are conversations with a
	// shop or its customers.
	case NotificationTypeQuestionAnswered, NotificationTypeReviewReply, NotificationTypeProductQuestion, NotificationTypeChatMessage:
		return PushCategoryQuestions
	case NotificationTypeProduct, NotificationTypeVoucher, NotificationTypeFollowReward:
		return PushCategoryShops
	case NotificationTypePriceDrop, NotificationTypeWishlistFlashSale:
		return PushCategoryWishlistDeals
	case NotificationTypeReviewReminder:
		return PushCategoryReviewReminders
	case NotificationTypeCartReminder:
		return PushCategoryCartReminders
	case NotificationTypePointsExpiring, NotificationTypeVouchersExpiring:
		return PushCategoryExpiryReminders
	case NotificationTypeShopNews:
		return PushCategoryShopNews
	default:
		return ""
	}
}

// Allows reports whether a notification type may be pushed.
func (p NotificationPreferences) Allows(notificationType string) bool {
	switch PushCategory(notificationType) {
	case PushCategoryOrders:
		return p.Orders
	case PushCategoryStockAlerts:
		return p.StockAlerts
	case PushCategoryQuestions:
		return p.Questions
	case PushCategoryShops:
		return p.Shops
	case PushCategoryWishlistDeals:
		return p.WishlistDeals
	case PushCategoryReviewReminders:
		return p.ReviewReminders
	case PushCategoryCartReminders:
		return p.CartReminders
	case PushCategoryExpiryReminders:
		return p.ExpiryReminders
	case PushCategoryShopNews:
		return p.ShopNews
	default:
		return false
	}
}

// PushMessage is what a device shows and what the app reads when tapped.
type PushMessage struct {
	Title string
	Body  string
	Data  map[string]string
}
