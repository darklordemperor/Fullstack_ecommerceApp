package model

// TabBadges are the numbers on the app's tab bar.
type TabBadges struct {
	// CartProducts counts each product once, whatever its variants and units.
	CartProducts        int   `json:"cart_products"`
	UnreadNotifications int64 `json:"unread_notifications"`
}
