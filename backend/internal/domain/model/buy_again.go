package model

// Why "buy again" added fewer units of a line than the order had.
const (
	BuyAgainUnavailable = "unavailable"
	BuyAgainSoldOut     = "sold_out"
	BuyAgainFewerLeft   = "fewer_left"
)

// BuyAgainLine is what happened to one line of the past order.
type BuyAgainLine struct {
	ProductID   ID     `json:"product_id"`
	Name        string `json:"name"`
	VariantName string `json:"variant_name,omitempty"`
	Requested   int    `json:"requested"`
	Added       int    `json:"added"`
	// Reason is empty when every unit was added.
	Reason string `json:"reason,omitempty"`
}

// BuyAgainResult is the cart after a past order was put back into it.
type BuyAgainResult struct {
	Cart  *Cart          `json:"cart"`
	Added int            `json:"added"`
	Lines []BuyAgainLine `json:"lines"`
}
