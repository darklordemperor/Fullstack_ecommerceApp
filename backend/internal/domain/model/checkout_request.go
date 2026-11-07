package model

import (
	"time"
)

// CheckoutRequest is the durable idempotency receipt for a checkout attempt.
// The request fingerprint prevents one key from being reused for different
// purchases; the stored result lets network retries return the first outcome.
type CheckoutRequest struct {
	ID                  ID        `json:"checkout_id"`
	UserID              ID        `json:"-"`
	Key                 string    `json:"-"`
	Fingerprint         string    `json:"-"`
	OrderIDs            []ID      `json:"order_ids"`
	OrderCount          int       `json:"order_count"`
	TotalSatang         int64     `json:"total_satang"`
	Cart                *Cart     `json:"cart,omitempty"`
	PaymentProvider     string    `json:"payment_provider,omitempty"`
	PaymentReference    string    `json:"payment_reference,omitempty"`
	PaymentClientSecret string    `json:"payment_client_secret,omitempty"`
	PaymentStatus       string    `json:"payment_status"`
	ExpiresAt           time.Time `json:"expires_at"`
	CreatedAt           time.Time `json:"-"`
	UpdatedAt           time.Time `json:"-"`
}
