package model

import "time"

// Orders a product's reviews can be listed in.
const (
	ReviewSortNewest  = "newest"
	ReviewSortHelpful = "helpful"
)

// ReviewVote is one customer's "this review helped me".
type ReviewVote struct {
	ID        ID        `json:"id"`
	ReviewID  ID        `json:"review_id"`
	ProductID ID        `json:"product_id"`
	UserID    ID        `json:"-"`
	CreatedAt time.Time `json:"created_at"`
}
