package model

import (
	"strings"
	"time"
	"unicode/utf8"
)

// What a customer asks for: their money back for the whole order, or the
// same items again.
const (
	ReturnKindRefund   = "refund"
	ReturnKindExchange = "exchange"
)

// Why the customer is returning the order.
const (
	ReturnReasonDamaged         = "damaged"
	ReturnReasonWrongItem       = "wrong_item"
	ReturnReasonNotAsDescribed  = "not_as_described"
	ReturnReasonChangedMind     = "changed_mind"
	ReturnReasonOther           = "other"
	ReturnNoteMaxLength         = 500
	ReturnOtherNoteMinLength    = 10
	ReturnSellerNoteMaxLength   = 500
	ReturnTrackingMaxLength     = 100
	ReturnMaxPhotos             = 3
	ReturnWindow                = 14 * 24 * time.Hour
	NotificationTypeReturn      = "return_update"
	ReturnNotificationEventData = "event"
)

// Where a return stands. A request waits for the shop; an approved return is
// sent back by the customer and received by the shop, which ends a refund
// return in a refund request (refund_requested) and an exchange in a
// shipped replacement (replacement_shipped). Rejected and cancelled
// requests are closed.
const (
	ReturnStatusRequested          = "requested"
	ReturnStatusApproved           = "approved"
	ReturnStatusRejected           = "rejected"
	ReturnStatusCancelled          = "cancelled"
	ReturnStatusShippedBack        = "shipped_back"
	ReturnStatusReceived           = "received"
	ReturnStatusRefundRequested    = "refund_requested"
	ReturnStatusReplacementShipped = "replacement_shipped"

	// Admin list filters (GET /admin/returns?status=).
	ReturnFilterOpen   = "open"
	ReturnFilterClosed = "closed"
	ReturnFilterAll    = "all"
)

// ReturnOpen reports whether a return still needs someone to act.
func ReturnOpen(status string) bool {
	switch status {
	case ReturnStatusRejected, ReturnStatusCancelled, ReturnStatusRefundRequested,
		ReturnStatusReplacementShipped:
		return false
	}
	return true
}

// ReturnRequest is a customer's request to return a delivered order (all of
// it) for a refund or an exchange. An order has at most one.
type ReturnRequest struct {
	ID         ID     `json:"id"`
	OrderID    ID     `json:"order_id"`
	CustomerID ID     `json:"-"`
	SellerID   ID     `json:"seller_id"`
	ShopName   string `json:"shop_name"`
	// CustomerName is shown to the shop.
	CustomerName string `json:"customer_name"`
	Kind         string `json:"kind"`
	Reason       string `json:"reason"`
	Note         string `json:"note,omitempty"`
	// Photos show what is wrong; at most ReturnMaxPhotos. Only the customer,
	// the shop and the admins get their links.
	Photos []ReviewPhoto `json:"photos,omitempty"`
	Status string        `json:"status"`
	// SellerNote is the shop's return instructions when approving, or why it
	// rejected the request.
	SellerNote          string `json:"seller_note,omitempty"`
	ReturnCarrier       string `json:"return_carrier,omitempty"`
	ReturnTracking      string `json:"return_tracking,omitempty"`
	ReplacementCarrier  string `json:"replacement_carrier,omitempty"`
	ReplacementTracking string `json:"replacement_tracking,omitempty"`
	RefundRequestID     *ID    `json:"refund_request_id,omitempty"`
	OrderTotalSatang    int64  `json:"order_total_satang"`
	// Items are the returned lines and units; Partial is true when they are
	// not the whole order. RefundSatang is what a refund return pays back.
	Items        []ReturnItem `json:"items"`
	Partial      bool         `json:"partial"`
	RefundSatang int64        `json:"refund_satang"`
	CreatedAt    time.Time    `json:"created_at"`
	UpdatedAt    time.Time    `json:"updated_at"`
	ResolvedAt   *time.Time   `json:"resolved_at,omitempty"`
	// RestockedAt is when the shop put a received refund return back into
	// stock; set at most once.
	RestockedAt *time.Time `json:"restocked_at,omitempty"`
}

// ReturnItem is an order line, or some of its units, being returned.
type ReturnItem struct {
	ProductID   ID     `json:"product_id"`
	VariantID   string `json:"variant_id,omitempty"`
	Name        string `json:"name"`
	VariantName string `json:"variant_name,omitempty"`
	Quantity    int    `json:"quantity"`
	PriceSatang int64  `json:"price_satang"`
	// BundleDiscountSatang is the returned units' part of the line's.
	BundleDiscountSatang int64 `json:"bundle_discount_satang,omitempty"`
}

// ReturnItemRequest picks a line of the order, and how many of its units,
// in POST /orders/{id}/returns.
type ReturnItemRequest struct {
	ProductID string `json:"product_id"`
	VariantID string `json:"variant_id"`
	Quantity  int    `json:"quantity"`
}

// ShareOf is part of total in the proportion part/whole, rounded half up
// (0 when whole is not positive).
func ShareOf(total, part, whole int64) int64 {
	if whole <= 0 || part <= 0 || total <= 0 {
		return 0
	}
	if part >= whole {
		return total
	}
	return (total*part*2 + whole) / (whole * 2)
}

// PartialRefundSatang is what returning items worth itemsSatang (at the
// prices paid, before discounts) refunds: their value less their share of
// the order's discounts. Shipping stays paid; only a whole-order return
// refunds the order total, shipping included.
func PartialRefundSatang(order Order, itemsSatang int64) int64 {
	refund := itemsSatang - ShareOf(order.DiscountSatang, itemsSatang, order.SubtotalSatang)
	return max(0, min(refund, order.TotalSatang))
}

// ReturnRequestCreate is POST /orders/{id}/returns. Items is optional: none,
// or every line in full, returns the whole order.
type ReturnRequestCreate struct {
	Kind   string              `json:"kind"`
	Reason string              `json:"reason"`
	Note   string              `json:"note"`
	Items  []ReturnItemRequest `json:"items"`
}

// Valid checks the kind, the reason and the note ("other" needs a few words).
func (r ReturnRequestCreate) Valid() bool {
	switch r.Kind {
	case ReturnKindRefund, ReturnKindExchange:
	default:
		return false
	}
	note := utf8.RuneCountInString(strings.TrimSpace(r.Note))
	switch r.Reason {
	case ReturnReasonDamaged, ReturnReasonWrongItem, ReturnReasonNotAsDescribed, ReturnReasonChangedMind:
	case ReturnReasonOther:
		if note < ReturnOtherNoteMinLength {
			return false
		}
	default:
		return false
	}
	return note <= ReturnNoteMaxLength
}

// ReturnDecision is the shop's approve (instructions, optional) or reject
// (reason, required) body.
type ReturnDecision struct {
	Note string `json:"note"`
}

// ReturnTrackingUpdate is the customer's return parcel or the shop's
// replacement parcel.
type ReturnTrackingUpdate struct {
	Carrier  string `json:"carrier"`
	Tracking string `json:"tracking"`
}

// Valid needs both, each at most ReturnTrackingMaxLength characters.
func (r ReturnTrackingUpdate) Valid() bool {
	carrier, tracking := strings.TrimSpace(r.Carrier), strings.TrimSpace(r.Tracking)
	return carrier != "" && tracking != "" &&
		utf8.RuneCountInString(carrier) <= ReturnTrackingMaxLength &&
		utf8.RuneCountInString(tracking) <= ReturnTrackingMaxLength
}

// ReturnRequestPage is a page of returns, newest first.
type ReturnRequestPage struct {
	Items []ReturnRequest `json:"items"`
	Meta  PageMeta        `json:"meta"`
}
