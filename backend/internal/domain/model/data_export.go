package model

import "time"

// DataExportFormatVersion changes when the export's shape changes, so tools
// reading saved exports can tell layouts apart. 2 added restock_alerts,
// 3 added product_questions, 4 added push_devices and push_preferences,
// 5 added payout_account (sellers only; null for everyone else),
// 6 added photos to each review, 7 added wishlist_deals to push_preferences,
// 8 added content_reports (reviews and questions the user reported),
// 9 added conversations and chat_messages (the user's chats with shops),
// 10 added return_requests, 11 added order_emails to push_preferences,
// 12 added review_votes (reviews the user marked as helpful), 13 added
// cart_items and saved_items (the cart and what is saved for later), 14 added
// quick_replies (a shop's saved chat answers), 15 added sessions (where the
// account is signed in), 16 added known_devices (where it signed in before),
// 17 added photo to chat_messages, 18 added shop_staff and
// shop_staff_activity, 19 added customer_note to orders, review_reminders to
// push_preferences and saved_vouchers, 20 added photos to return_requests
// and to the messages of support_tickets, 21 added shop_news (what a shop told
// its followers) and shop_news to push_preferences, 22 added the estimated
// delivery days to orders and cart_reminders to push_preferences,
// 23 added chat_auto_reply (what a shop answers while it is away; null without
// one) and automatic to chat_messages, 24 added shop_sections (how a shop
// arranges its page), 25 added bundle_discount_satang to the items of orders
// and return_requests, 26 added point_lots, point_entries and
// points_discount_satang to orders, 27 added expiry_reminders to
// push_preferences, 28 added ship_by to orders, 29 added
// wishlist_shared_since, 30 added by_shop to refund_requests,
// 31 added split_from to orders.
const DataExportFormatVersion = 31

// PersonalDataExport is everything the marketplace stores about a user that
// the user can take with them (GET /users/me/export). Lists are never null.
type PersonalDataExport struct {
	FormatVersion  int             `json:"format_version"`
	ExportedAt     time.Time       `json:"exported_at"`
	Profile        *User           `json:"profile"`
	Addresses      []Address       `json:"addresses"`
	Orders         []Order         `json:"orders"`
	RefundRequests []RefundRequest `json:"refund_requests"`
	SupportTickets []SupportTicket `json:"support_tickets"`
	Reviews        []Review        `json:"reviews"`
	ReviewVotes    []ReviewVote    `json:"review_votes"`
	CartItems      []CartItem      `json:"cart_items"`
	SavedItems     []SavedCartItem `json:"saved_items"`
	Wishlist       []WishlistEntry `json:"wishlist"`
	// WishlistSharedSince is when the user made a link to the wishlist, null
	// while it is private; the link itself is a key and is left out.
	WishlistSharedSince *time.Time            `json:"wishlist_shared_since"`
	RecentlyViewed      []RecentlyViewedEntry `json:"recently_viewed"`
	FollowedSellers     []ExportedFollow      `json:"followed_sellers"`
	Notifications       []AppNotification     `json:"notifications"`
	RestockAlerts       []RestockAlert        `json:"restock_alerts"`
	SavedVouchers       []SavedVoucher        `json:"saved_vouchers"`
	ProductQuestions    []ProductQuestion     `json:"product_questions"`
	ContentReports      []ContentReport       `json:"content_reports"`
	// Conversations are the user's chats with shops as a customer, with
	// every message in them.
	Conversations []Conversation `json:"conversations"`
	ChatMessages  []ChatMessage  `json:"chat_messages"`
	// ReturnRequests are the user's returns and exchanges.
	ReturnRequests []ReturnRequest `json:"return_requests"`
	// PushDevices lists registered devices by platform and date; the device
	// tokens themselves are never exported.
	PushDevices     []PushToken             `json:"push_devices"`
	PushPreferences NotificationPreferences `json:"push_preferences"`
	PayoutAccount   *PayoutAccount          `json:"payout_account"`
	ChatAutoReply   *ChatAutoReply          `json:"chat_auto_reply"`
	ShopSections    ShopSections            `json:"shop_sections"`
	PointLots       []PointLot              `json:"point_lots"`
	PointEntries    []PointEntry            `json:"point_entries"`
	// QuickReplies are the answers a seller saved for chats.
	QuickReplies []string `json:"quick_replies"`
	// ShopNews is what a seller told the shop's followers.
	ShopNews []ShopNews `json:"shop_news"`
	// Sessions are the signed-in devices, never their tokens.
	Sessions []Session `json:"sessions"`
	// KnownDevices are the devices whose sign-in is no longer news.
	KnownDevices []KnownDevice `json:"known_devices"`
	// ShopStaff is the user's work for a shop and invitations to it;
	// ShopStaffActivity is what they did there.
	ShopStaff         []ShopStaff         `json:"shop_staff"`
	ShopStaffActivity []ShopStaffActivity `json:"shop_staff_activity"`
}

// PersonalActivity is the engagement data read for an export.
type PersonalActivity struct {
	Reviews             []Review
	ReviewVotes         []ReviewVote
	CartItems           []CartItem
	SavedItems          []SavedCartItem
	Wishlist            []WishlistEntry
	WishlistSharedSince *time.Time
	RecentlyViewed      []RecentlyViewedEntry
	Follows             []SellerFollow
	Notifications       []AppNotification
	RestockAlerts       []RestockAlert
	SavedVouchers       []SavedVoucher
	ProductQuestions    []ProductQuestion
	ContentReports      []ContentReport
	Conversations       []Conversation
	ChatMessages        []ChatMessage
	ReturnRequests      []ReturnRequest
	PushDevices         []PushToken
	PushPreferences     NotificationPreferences
	PayoutAccount       *PayoutAccount
	QuickReplies        []string
	ChatAutoReply       *ChatAutoReply
	ShopSections        ShopSections
	PointLots           []PointLot
	PointEntries        []PointEntry
	ShopNews            []ShopNews
	ShopStaff           []ShopStaff
	ShopStaffActivity   []ShopStaffActivity
	Sessions            []Session
}

// ExportedFollow is a followed seller in an export.
type ExportedFollow struct {
	SellerID             ID        `json:"seller_id"`
	NotificationsEnabled bool      `json:"notifications_enabled"`
	CreatedAt            time.Time `json:"created_at"`
}
