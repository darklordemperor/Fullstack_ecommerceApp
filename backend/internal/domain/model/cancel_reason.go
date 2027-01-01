package model

// Why an order was cancelled before it was paid. A customer may pick one of
// CustomerCancelReasons; the others are set by the system.
const (
	CancelReasonChangedMind    = "changed_mind"
	CancelReasonWrongItem      = "wrong_item"
	CancelReasonWrongAddress   = "wrong_address"
	CancelReasonFoundCheaper   = "found_cheaper"
	CancelReasonShippingCost   = "shipping_cost"
	CancelReasonPaymentProblem = "payment_problem"
	CancelReasonOther          = "other"

	// CancelReasonExpired is an order nobody paid in time.
	CancelReasonExpired = "expired"
	// CancelReasonPaymentFailed is an order whose payment the provider refused.
	CancelReasonPaymentFailed = "payment_failed"
	// CancelReasonNotGiven counts orders without a reason; it is never stored.
	CancelReasonNotGiven = "not_given"
)

// ValidCustomerCancelReason tells whether a customer may give the reason.
func ValidCustomerCancelReason(reason string) bool {
	switch reason {
	case CancelReasonChangedMind, CancelReasonWrongItem, CancelReasonWrongAddress, CancelReasonFoundCheaper,
		CancelReasonShippingCost, CancelReasonPaymentProblem, CancelReasonOther:
		return true
	default:
		return false
	}
}

// CancelReasonOrders counts the cancelled orders with one reason.
type CancelReasonOrders struct {
	Reason string `json:"reason"`
	Orders int64  `json:"orders"`
}
