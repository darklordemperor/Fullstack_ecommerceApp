package model

// Languages the app speaks. An order placed by an app that did not say its
// language is mailed about in both.
const (
	LanguageEnglish = "en"
	LanguageThai    = "th"
)

// What an order email tells the customer.
const (
	OrderEmailPaid      = "paid"
	OrderEmailShipped   = "shipped"
	OrderEmailDelivered = "delivered"
	OrderEmailRefunded  = "refunded"
)

// OrderEmail is the content of one order email. A payment can cover several
// orders, the other events have one.
type OrderEmail struct {
	Event  string
	Orders []Order
}

// Mailed reports whether a notification is also sent by email.
func (n AppNotification) Mailed() bool {
	return n.Type == NotificationTypeNewSignIn || n.EmailTo != "" || n.OrderEmailEvent() != ""
}

// OrderEmailEvent says which order email a notification is also sent as;
// empty means none.
func (n AppNotification) OrderEmailEvent() string {
	switch {
	case n.Type == NotificationTypePayment:
		return OrderEmailPaid
	case n.Type == NotificationTypeShipment && n.Data["status"] == OrderStatusShipped:
		return OrderEmailShipped
	case n.Type == NotificationTypeShipment && n.Data["status"] == OrderStatusDelivered:
		return OrderEmailDelivered
	case n.Type == NotificationTypeRefund && n.Data["status"] == RefundStatusCompleted:
		return OrderEmailRefunded
	default:
		return ""
	}
}
