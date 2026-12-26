package model

// ProductCard is what a product list shows of a product. The names are those
// of Product, so a client reads both the same way.
type ProductCard struct {
	ID            ID      `json:"id"`
	SellerID      ID      `json:"seller_id"`
	SellerName    string  `json:"seller_name"`
	Name          string  `json:"name"`
	PriceSatang   int64   `json:"price_satang"`
	Stock         int     `json:"stock"`
	Category      string  `json:"category"`
	RatingAverage float64 `json:"rating_average"`
	RatingCount   int64   `json:"rating_count"`
	SoldCount     int64   `json:"sold_count"`
	// Images holds the first photo only.
	Images    []string          `json:"images"`
	FlashSale *ProductFlashSale `json:"flash_sale,omitempty"`
}

// ProductCardPage is a ProductPage of cards.
type ProductCardPage struct {
	Items          []ProductCard `json:"items"`
	Meta           PageMeta      `json:"meta"`
	CorrectedQuery string        `json:"corrected_query,omitempty"`
}

// RelatedProductCards are RelatedProducts as cards.
type RelatedProductCards struct {
	BoughtTogether []ProductCard `json:"bought_together"`
	Similar        []ProductCard `json:"similar"`
}

func (p Product) Card() ProductCard {
	images := []string{}
	if len(p.Images) > 0 {
		images = p.Images[:1]
	}
	return ProductCard{
		ID: p.ID, SellerID: p.SellerID, SellerName: p.SellerName, Name: p.Name,
		PriceSatang: p.PriceSatang, Stock: p.Stock, Category: p.Category,
		RatingAverage: p.RatingAverage, RatingCount: p.RatingCount, SoldCount: p.SoldCount,
		Images: images, FlashSale: p.FlashSale,
	}
}

// ProductCards are the cards of products; never nil, so that JSON has a list.
func ProductCards(products []Product) []ProductCard {
	cards := make([]ProductCard, len(products))
	for i, product := range products {
		cards[i] = product.Card()
	}
	return cards
}
