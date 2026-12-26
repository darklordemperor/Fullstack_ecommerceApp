package model

// Limits of a quantity discount.
const (
	QuantityDiscountMinUnits   = 2
	QuantityDiscountMaxUnits   = 100
	QuantityDiscountMaxPercent = 90
)

// QuantityDiscount takes a percentage off every unit of a cart line with at
// least MinQuantity units: "buy 3, save 10%". Each variant is a line of its
// own. It never adds to a flash sale.
type QuantityDiscount struct {
	MinQuantity     int `json:"min_quantity"`
	DiscountPercent int `json:"discount_percent"`
}

func (d QuantityDiscount) Valid() bool {
	return d.MinQuantity >= QuantityDiscountMinUnits && d.MinQuantity <= QuantityDiscountMaxUnits &&
		d.DiscountPercent >= 1 && d.DiscountPercent <= QuantityDiscountMaxPercent
}

// QuantityDiscountFor is the percentage off for that many units of one line;
// 0 while a flash sale prices the product.
func (p *Product) QuantityDiscountFor(quantity int) int {
	if p.QuantityDiscount == nil || p.FlashSale != nil || quantity < p.QuantityDiscount.MinQuantity {
		return 0
	}
	return p.QuantityDiscount.DiscountPercent
}
