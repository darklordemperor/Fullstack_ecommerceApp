package model

import "time"

// Notifications about orders that are not on their way yet.
const (
	// NotificationTypeShipDue tells a shop, once a day, how many orders it
	// should hand over that day. Data holds "orders".
	NotificationTypeShipDue = "ship_due"
	// NotificationTypeOrderLate tells a customer, once per order, that the
	// shop did not ship it in time. Data holds "order_id", "order_number" and
	// "shop".
	NotificationTypeOrderLate = "order_late"
)

// Who hears next of an order that is not shipped: the shop on the day it
// should go, then its customer. Nobody does for an order without the field:
// its shop did not say how long it takes, or everyone was told.
const (
	ShipAlertShop     = "shop"
	ShipAlertCustomer = "customer"
)

// ShipAlertHour is when the alerts of a Bangkok day go out.
const ShipAlertHour = 9

// ShipLateAfter keeps an order placed late in the evening, which its shop
// could not ship the same day any more, from being called late at 9.
const ShipLateAfter = 24 * time.Hour

// BangkokDayStart is midnight in Thailand of the day that at falls on.
func BangkokDayStart(at time.Time) time.Time {
	local := at.In(bangkok)
	return time.Date(local.Year(), local.Month(), local.Day(), 0, 0, 0, 0, bangkok)
}

// AwaitsShipping reports whether the shop still has to ship the paid order.
func (o Order) AwaitsShipping() bool {
	return o.PaymentStatus == PaymentStatusPaid && (o.Status == OrderStatusPaid || o.Status == OrderStatusProcessing)
}
