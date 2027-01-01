package model

import "strings"

// OrderListQuery chooses which of a customer's or a shop's orders to list.
type OrderListQuery struct {
	Page PageRequest
	// Search holds words for the products, the other side (the shop, or for a
	// shop its customer), the tracking number or the end of the order's id;
	// empty finds every order.
	Search string
	// Statuses keeps only orders in one of them; empty keeps all.
	Statuses []string
}

// ParseOrderStatuses reads order statuses separated by commas. It reports
// false for one that does not exist; an empty text is no restriction.
func ParseOrderStatuses(raw string) ([]string, bool) {
	if raw == "" {
		return nil, true
	}
	statuses := strings.Split(raw, ",")
	for _, status := range statuses {
		switch status {
		case OrderStatusPendingPayment, OrderStatusPaid, OrderStatusProcessing,
			OrderStatusShipped, OrderStatusDelivered, OrderStatusCancelled, OrderStatusRefunded:
		default:
			return nil, false
		}
	}
	return statuses, true
}
