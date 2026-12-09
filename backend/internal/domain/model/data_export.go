package model

import "time"

// DataExportFormatVersion changes when the export's shape changes, so tools
// reading saved exports can tell layouts apart. 2 added restock_alerts,
// 3 added product_questions, 4 added push_devices and push_preferences,
// 5 added payout_account (sellers only; null for everyone else),
// 6 added photos to each review, 7 added wishlist_deals to push_preferences,
// 8 added content_reports (reviews and questions the user reported).
const DataExportFormatVersion = 8

// PersonalDataExport is everything the marketplace stores about a user that
// the user can take with them (GET /users/me/export). Lists are never null.
type PersonalDataExport struct {
	FormatVersion    int                   `json:"format_version"`
	ExportedAt       time.Time             `json:"exported_at"`
	Profile          *User                 `json:"profile"`
	Addresses        []Address             `json:"addresses"`
	Orders           []Order               `json:"orders"`
	RefundRequests   []RefundRequest       `json:"refund_requests"`
	SupportTickets   []SupportTicket       `json:"support_tickets"`
	Reviews          []Review              `json:"reviews"`
	Wishlist         []WishlistEntry       `json:"wishlist"`
	RecentlyViewed   []RecentlyViewedEntry `json:"recently_viewed"`
	FollowedSellers  []ExportedFollow      `json:"followed_sellers"`
	Notifications    []AppNotification     `json:"notifications"`
	RestockAlerts    []RestockAlert        `json:"restock_alerts"`
	ProductQuestions []ProductQuestion     `json:"product_questions"`
	ContentReports   []ContentReport       `json:"content_reports"`
	// PushDevices lists registered devices by platform and date; the device
	// tokens themselves are never exported.
	PushDevices     []PushToken             `json:"push_devices"`
	PushPreferences NotificationPreferences `json:"push_preferences"`
	PayoutAccount   *PayoutAccount          `json:"payout_account"`
}

// PersonalActivity is the engagement data read for an export.
type PersonalActivity struct {
	Reviews          []Review
	Wishlist         []WishlistEntry
	RecentlyViewed   []RecentlyViewedEntry
	Follows          []SellerFollow
	Notifications    []AppNotification
	RestockAlerts    []RestockAlert
	ProductQuestions []ProductQuestion
	ContentReports   []ContentReport
	PushDevices      []PushToken
	PushPreferences  NotificationPreferences
	PayoutAccount    *PayoutAccount
}

// ExportedFollow is a followed seller in an export.
type ExportedFollow struct {
	SellerID             ID        `json:"seller_id"`
	NotificationsEnabled bool      `json:"notifications_enabled"`
	CreatedAt            time.Time `json:"created_at"`
}
