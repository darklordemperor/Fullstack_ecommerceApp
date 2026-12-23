package model

// RelatedProducts are the products shown under another one.
type RelatedProducts struct {
	// BoughtTogether were paid for in the same checkouts, most often first.
	BoughtTogether []Product `json:"bought_together"`
	// Similar have the same category and, when enough do, about the same price.
	Similar []Product `json:"similar"`
}

// CategoryPicks asks for products of a category that can be bought now.
type CategoryPicks struct {
	Category string
	// MinSatang and MaxSatang bound the price; 0 leaves it open.
	MinSatang, MaxSatang int64
	Exclude              []ID
	// NotSeller leaves out one shop, unless it is zero.
	NotSeller ID
	Limit     int
}
