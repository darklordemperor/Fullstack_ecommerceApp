package model

import (
	"strings"
	"time"
	"unicode/utf8"
)

// Limits of shop news.
const (
	ShopNewsMinLength = 5
	ShopNewsMaxLength = 300
	// ShopNewsPerWeek counts what was sent in the last seven days, removed
	// news included: its followers were notified all the same.
	ShopNewsPerWeek = 2
	ShopNewsShown   = 10
)

const (
	NotificationTypeShopNews = "shop_news"
	PushCategoryShopNews     = "shop_news"
)

// ShopNews is a short message of a shop to its followers.
type ShopNews struct {
	ID         ID         `json:"id"`
	SellerID   ID         `json:"seller_id"`
	SellerName string     `json:"seller_name"`
	Text       string     `json:"text"`
	ProductID  *ID        `json:"product_id,omitempty"`
	CreatedAt  time.Time  `json:"created_at"`
	RemovedAt  *time.Time `json:"removed_at,omitempty"`
}

type ShopNewsRequest struct {
	Text      string `json:"text"`
	ProductID string `json:"product_id"`
}

// Normalized puts the text on one line.
func (r ShopNewsRequest) Normalized() ShopNewsRequest {
	r.Text = strings.Join(strings.Fields(r.Text), " ")
	r.ProductID = strings.TrimSpace(r.ProductID)
	return r
}

func (r ShopNewsRequest) Valid() bool {
	length := utf8.RuneCountInString(r.Text)
	return length >= ShopNewsMinLength && length <= ShopNewsMaxLength
}

// ShopNewsOverview is what the shop's own page shows.
type ShopNewsOverview struct {
	Items []ShopNews `json:"items"`
	// LeftThisWeek is how many more can be sent now.
	LeftThisWeek int `json:"left_this_week"`
}
