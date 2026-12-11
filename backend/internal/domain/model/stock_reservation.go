package model

import "time"

const (
	StockReservationReserved    = "reserved"
	StockReservationCommitted   = "committed"
	StockReservationReleased    = "released"
	StockReservationUnavailable = "unavailable"
	StockReservationMixed       = "mixed"

	InventoryMovementReserved  = "reserved"
	InventoryMovementCommitted = "committed"
	InventoryMovementReleased  = "released"
	// InventoryMovementRestocked puts a returned line back into stock, once
	// per reservation (the ledger is unique per reservation and type).
	InventoryMovementRestocked = "restocked"
)

// StockReservation is the durable inventory claim for one checkout line.
// Product stock and this record are changed in the same MongoDB transaction.
type StockReservation struct {
	ID          ID         `json:"id"`
	CheckoutID  ID         `json:"checkout_id"`
	UserID      ID         `json:"user_id"`
	SellerID    ID         `json:"seller_id"`
	ProductID   ID         `json:"product_id"`
	ProductName string     `json:"product_name"`
	VariantID   string     `json:"variant_id,omitempty"`
	Quantity    int        `json:"quantity"`
	Status      string     `json:"status"`
	Reason      string     `json:"reason,omitempty"`
	ExpiresAt   time.Time  `json:"expires_at"`
	PurgeAt     *time.Time `json:"-"`
	CreatedAt   time.Time  `json:"created_at"`
	UpdatedAt   time.Time  `json:"updated_at"`
}

// CheckoutInventoryStatus is the customer-safe projection of checkout,
// payment, and inventory state for one owned order.
type CheckoutInventoryStatus struct {
	CheckoutID ID `json:"checkout_id"`
	OrderID    ID `json:"order_id"`
	// OrderIDs lists every order of the checkout; cancel and pay-again act
	// on all of them together.
	OrderIDs          []ID                      `json:"order_ids"`
	PaymentStatus     string                    `json:"payment_status"`
	PaymentProvider   string                    `json:"payment_provider,omitempty"`
	ReservationStatus string                    `json:"reservation_status"`
	ExpiresAt         time.Time                 `json:"expires_at"`
	UpdatedAt         time.Time                 `json:"updated_at"`
	Reservations      []CheckoutReservationLine `json:"reservations"`
}

type CheckoutReservationLine struct {
	ProductID   ID     `json:"product_id"`
	ProductName string `json:"product_name"`
	VariantID   string `json:"variant_id,omitempty"`
	Quantity    int    `json:"quantity"`
	Status      string `json:"status"`
	Reason      string `json:"reason,omitempty"`
}

// InventoryMovement is an immutable seller-facing audit entry. Delta is the
// change to available stock: reserve is negative, release and restock are
// positive, and a payment commit is zero because stock was already removed
// at reservation.
type InventoryMovement struct {
	ID            ID        `json:"id"`
	ReservationID ID        `json:"reservation_id"`
	CheckoutID    ID        `json:"checkout_id"`
	SellerID      ID        `json:"seller_id"`
	ProductID     ID        `json:"product_id"`
	ProductName   string    `json:"product_name"`
	VariantID     string    `json:"variant_id,omitempty"`
	Quantity      int       `json:"quantity"`
	Delta         int       `json:"delta"`
	Type          string    `json:"type"`
	Reason        string    `json:"reason"`
	CreatedAt     time.Time `json:"created_at"`
}

type InventoryMovementPage struct {
	Items []InventoryMovement `json:"items"`
	Meta  PageMeta            `json:"meta"`
}

type AdminStockReservationRow struct {
	ID             ID        `json:"id"`
	CheckoutID     ID        `json:"checkout_id"`
	UserID         ID        `json:"user_id"`
	SellerID       ID        `json:"seller_id"`
	ProductID      ID        `json:"product_id"`
	ProductName    string    `json:"product_name"`
	VariantID      string    `json:"variant_id,omitempty"`
	Quantity       int       `json:"quantity"`
	Status         string    `json:"status"`
	PaymentStatus  string    `json:"payment_status"`
	Issue          string    `json:"issue"`
	OverdueSeconds int64     `json:"overdue_seconds"`
	ExpiresAt      time.Time `json:"expires_at"`
	CreatedAt      time.Time `json:"created_at"`
	UpdatedAt      time.Time `json:"updated_at"`
}

type AdminStockReservationPage struct {
	Items []AdminStockReservationRow `json:"items"`
	Meta  PageMeta                   `json:"meta"`
}

// PaymentWebhookEvent is the durable idempotency receipt for a provider event.
// Its string ID is the provider's globally unique event identifier.
type PaymentWebhookEvent struct {
	ID         string    `json:"id"`
	Provider   string    `json:"provider"`
	Kind       string    `json:"kind"`
	Reference  string    `json:"reference"`
	Status     string    `json:"status"`
	ReceivedAt time.Time `json:"received_at"`
	PurgeAt    time.Time `json:"-"`
}
