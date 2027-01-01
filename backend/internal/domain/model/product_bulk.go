package model

// MaxBulkProducts is how many products one change covers: a full page of the
// seller's list.
const MaxBulkProducts = 100

// ProductBulkChange changes several products of a shop the same way: on or off
// the shop, or to another category. Exactly one of the two is set.
type ProductBulkChange struct {
	ProductIDs []ID    `json:"product_ids"`
	Hidden     *bool   `json:"hidden"`
	Category   *string `json:"category"`
}

// Valid tells whether the change names products and one thing to change.
func (c ProductBulkChange) Valid() bool {
	return len(c.ProductIDs) > 0 && len(c.ProductIDs) <= MaxBulkProducts && (c.Hidden == nil) != (c.Category == nil)
}

// Changes tells whether the product is not yet the way it should be.
func (c ProductBulkChange) Changes(product *Product) bool {
	if c.Hidden != nil {
		return product.Hidden != *c.Hidden
	}
	return product.Category != *c.Category
}
