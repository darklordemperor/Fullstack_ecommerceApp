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

// ReceiptDocument is a rendered receipt ready to download.
type ReceiptDocument struct {
	Filename    string
	ContentType string
	Content     []byte
}

// HasReceipt reports whether a customer can download a receipt for the
// order: once its payment succeeded, including orders refunded later.
func (o Order) HasReceipt() bool {
	return o.PaymentStatus == PaymentStatusPaid || o.PaymentStatus == PaymentStatusRefunded
}
