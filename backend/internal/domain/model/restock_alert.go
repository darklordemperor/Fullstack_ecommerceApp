package model

import "time"

// Restock alert states. A waiting alert is notified once, when its product
// has stock again; subscribing again starts a new cycle.
const (
	RestockAlertWaiting  = "waiting"
	RestockAlertNotified = "notified"
)

// NotificationTypeBackInStock tells a customer a product they asked about
// can be bought again. Its Data holds "product_id".
const NotificationTypeBackInStock = "back_in_stock"

// RestockAlert is one customer's request to hear when a sold-out product is
// back. There is at most one per customer and product.
type RestockAlert struct {
	ID           ID         `json:"id"`
	UserID       ID         `json:"-"`
	ProductID    ID         `json:"product_id"`
	SellerID     ID         `json:"-"`
	Status       string     `json:"status"`
	SubscribedAt time.Time  `json:"subscribed_at"`
	NotifiedAt   *time.Time `json:"notified_at,omitempty"`
}

// RestockAlertStatus is the signed-in customer's state for one product.
type RestockAlertStatus struct {
	Subscribed bool `json:"subscribed"`
}

// RestockDemand is how many customers wait for one of a seller's products.
type RestockDemand struct {
	ProductID   ID     `json:"product_id"`
	ProductName string `json:"product_name"`
	Waiting     int64  `json:"waiting"`
}
