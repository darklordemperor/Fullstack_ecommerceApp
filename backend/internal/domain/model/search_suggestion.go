package model

const (
	MinSuggestionQuery  = 2
	MaxSuggestionQuery  = 60
	MaxSuggestedProduct = 6
	MaxSuggestedShop    = 3
)

// ProductSuggestion is a product whose name contains what was typed so far.
type ProductSuggestion struct {
	ID    ID     `json:"id"`
	Name  string `json:"name"`
	Image string `json:"image,omitempty"`
}

// ShopSuggestion is a shop whose name contains what was typed so far.
type ShopSuggestion struct {
	SellerID ID     `json:"seller_id"`
	Slug     string `json:"slug"`
	ShopName string `json:"shop_name"`
	LogoURL  string `json:"logo_url,omitempty"`
}

// SearchSuggestions are shown while a customer types a search. Categories
// are matched by the app, which knows their names in both languages.
type SearchSuggestions struct {
	Products []ProductSuggestion `json:"products"`
	Shops    []ShopSuggestion    `json:"shops"`
}
