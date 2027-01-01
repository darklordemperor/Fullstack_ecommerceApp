package model

import (
	"time"
)

const (
	ProductMinPriceSatang int64 = 100
	ProductMaxPriceSatang int64 = 100_000_000
)

type Product struct {
	ID          ID               `json:"id"`
	SellerID    ID               `json:"seller_id"`
	SellerName  string           `json:"seller_name"`
	Name        string           `json:"name"`
	Description string           `json:"description"`
	Price       float64          `json:"price"`
	PriceSatang int64            `json:"price_satang"`
	Stock       int              `json:"stock"`
	Category    string           `json:"category"`
	Images      []string         `json:"images"`
	Variants    []ProductVariant `json:"variants"`
	// Hidden products left the shop but keep their reviews, sales history and
	// place in wishlists. Only their seller and admins see them.
	Hidden bool `json:"hidden,omitempty"`
	// PublishAt is when a hidden product goes on sale by itself.
	PublishAt *time.Time `json:"publish_at,omitempty"`
	// Unannounced products were never on sale: followers hear about them when
	// they are first shown.
	Unannounced bool `json:"-"`
	// QuantityDiscount has its own request; editing the product keeps it.
	QuantityDiscount *QuantityDiscount      `json:"quantity_discount,omitempty"`
	Specifications   []ProductSpecification `json:"specifications,omitempty"`
	SizeTable        *SizeTable             `json:"size_table,omitempty"`
	RatingAverage    float64                `json:"rating_average"`
	RatingCount      int64                  `json:"rating_count"`
	WishlistCount    int64                  `json:"wishlist_count"`
	UniqueViewCount  int64                  `json:"unique_view_count"`
	SoldCount        int64                  `json:"sold_count"`
	CreatedAt        time.Time              `json:"created_at"`
	UpdatedAt        time.Time              `json:"updated_at"`
	// FlashSale is the product's active flash sale, attached when the
	// product is read for shoppers. It is never stored on the product.
	FlashSale *ProductFlashSale `json:"flash_sale,omitempty"`
}

// ProductScheduleDays is how far ahead a product can be scheduled.
const ProductScheduleDays = 90

// HideProductRequest optionally says when the hidden product comes back.
type HideProductRequest struct {
	PublishAt *time.Time `json:"publish_at"`
}

// CopyProductRequest optionally names the copy.
type CopyProductRequest struct {
	Name string `json:"name"`
}

type ProductRequest struct {
	// PublishAt keeps a new product hidden until then; edits ignore it.
	PublishAt   *time.Time              `json:"publish_at"`
	Name        string                  `json:"name"`
	Description string                  `json:"description"`
	Price       float64                 `json:"price"`
	Stock       int                     `json:"stock"`
	Category    string                  `json:"category"`
	Images      []string                `json:"images"`
	Variants    []ProductVariantRequest `json:"variants"`
	// Specifications and SizeTable are nil in requests of apps that do not
	// know them; an edit keeps them, and empty ones take them off.
	Specifications *[]ProductSpecification `json:"specifications"`
	SizeTable      *SizeTable              `json:"size_table"`
}

// ProductVariant is an independently stocked, purchasable SKU. ID is a stable
// application-generated identifier so existing MongoDB product IDs and routes
// remain unchanged.
type ProductVariant struct {
	ID          string            `json:"id"`
	SKU         string            `json:"sku"`
	Name        string            `json:"name"`
	Options     map[string]string `json:"options"`
	Price       float64           `json:"price"`
	PriceSatang int64             `json:"price_satang"`
	Stock       int               `json:"stock"`
	Active      bool              `json:"active"`
	// Image is the one of the product's photos that shows this variant.
	Image string `json:"image,omitempty"`
}

type ProductVariantRequest struct {
	ID      string            `json:"id"`
	SKU     string            `json:"sku"`
	Name    string            `json:"name"`
	Options map[string]string `json:"options"`
	Price   float64           `json:"price"`
	Stock   int               `json:"stock"`
	Active  *bool             `json:"active"`
	// Image is nil in requests of apps that do not know it; an edit keeps it.
	Image *string `json:"image"`
}

type ProductQuery struct {
	Category string
	Search   string
	Sort     string
	Page     int
	Limit    int
	SellerID *ID
	// MinRating keeps products rated at least this much on average (1-5);
	// 0 keeps all, unrated ones included.
	MinRating      int
	MinPriceSatang *int64
	MaxPriceSatang *int64
}

type ProductSoldIncrement struct {
	ProductID ID
	Quantity  int64
}

type PageMeta struct {
	Page        int   `json:"page"`
	Limit       int   `json:"limit"`
	Total       int64 `json:"total"`
	TotalPages  int   `json:"total_pages"`
	HasNext     bool  `json:"has_next"`
	HasPrevious bool  `json:"has_previous"`
}

type ProductPage struct {
	Items []Product `json:"items"`
	Meta  PageMeta  `json:"meta"`
	// CorrectedQuery is set when the search had no results as typed and these
	// are the results for the corrected words.
	CorrectedQuery string `json:"corrected_query,omitempty"`
}

// PaidSales is a batch of paid checkouts and the units they sold per product.
type PaidSales struct {
	CheckoutIDs []ID
	Units       map[ID]int64
}
