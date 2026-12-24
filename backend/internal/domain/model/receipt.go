package model

import "time"

// Receipt languages. The receipt's labels and dates follow the language;
// product names and addresses stay as the order recorded them.
const (
	ReceiptLanguageEnglish = "en"
	ReceiptLanguageThai    = "th"
)

// Receipt is what a receipt document is rendered from: one paid order, as
// the order recorded it, in the customer's language.
type Receipt struct {
	Order    Order
	Language string
	IssuedAt time.Time
}

// ReceiptDocument is a rendered receipt or packing slip ready to download.
type ReceiptDocument struct {
	Filename    string
	ContentType string
	Content     []byte
}

// PackingSlip is the sheet a seller puts into an order's parcel. It names no
// prices, so a parcel can be a gift.
type PackingSlip struct {
	Order    Order
	Language string
}

// MaxOrderExport is how many orders one CSV file may hold.
const MaxOrderExport = 5000

// HasPackingSlip reports whether the seller has a parcel to pack or has
// packed one: the order is paid and was not cancelled or refunded.
func (o Order) HasPackingSlip() bool {
	switch o.Status {
	case OrderStatusPaid, OrderStatusProcessing, OrderStatusShipped, OrderStatusDelivered:
		return o.PaymentStatus == PaymentStatusPaid
	default:
		return false
	}
}

// HasReceipt reports whether a customer can download a receipt for the
// order: once its payment succeeded, including orders refunded later.
func (o Order) HasReceipt() bool {
	return o.PaymentStatus == PaymentStatusPaid || o.PaymentStatus == PaymentStatusRefunded
}
