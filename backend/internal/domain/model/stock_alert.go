package model

import "time"

// NotificationTypeLowStock tells a seller that a product is running out. Its
// Data holds "product_id", "product_name" and "left" (what is left, per
// variant if there are any).
const NotificationTypeLowStock = "low_stock"

// NotificationTypeAddressChanged tells a shop that a paid order goes to
// another address.
const NotificationTypeAddressChanged = "address_changed"

// NotificationTypeOrderReceived tells a shop that the customer confirmed that
// an order arrived.
const NotificationTypeOrderReceived = "order_received"

// NotificationTypeOrderCancelled tells a customer that the shop cancelled a
// paid order. Its Data holds "order_id", "order_number", "shop" and "reason".
const NotificationTypeOrderCancelled = "order_cancelled"

// MaxStockAlertThreshold is the highest limit a seller can set.
const MaxStockAlertThreshold = 9999

// StockAlert is a seller's wish to hear when a product has Threshold units or
// fewer. There is at most one per product; on a product with variants it
// watches each active variant.
type StockAlert struct {
	ID        ID        `json:"-"`
	SellerID  ID        `json:"-"`
	ProductID ID        `json:"product_id"`
	Threshold int       `json:"threshold"`
	UpdatedAt time.Time `json:"updated_at"`
}

// LowStockChange is an alert whose product has other lines at or below the
// limit than when the seller was last told.
type LowStockChange struct {
	AlertID   ID
	SellerID  ID
	ProductID ID
	// Revision counts the changes handled so far; it makes each one happen once.
	Revision    int64
	ProductName string
	// Low is every line at or below the limit now. Fresh is the part of it
	// the seller has not been told about.
	Low   []LowStockLine
	Fresh []LowStockLine
}

// LowStockLine is a product (empty variant) or one of its variants.
type LowStockLine struct {
	VariantID string
	Name      string
	Stock     int
}
