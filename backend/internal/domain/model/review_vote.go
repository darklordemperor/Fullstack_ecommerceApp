package model

import "time"

// Orders a product's reviews can be listed in.
const (
	ReviewSortNewest  = "newest"
	ReviewSortHelpful = "helpful"
)

// ReviewQuery chooses which of a product's reviews to list, and in what order.
type ReviewQuery struct {
	Sort string
	// Rating keeps only reviews with exactly this many stars; 0 keeps all.
	Rating int
	// WithPhotos keeps only reviews with at least one photo.
	WithPhotos  bool
	Page, Limit int
}

// ReviewVote is one customer's "this review helped me".
type ReviewVote struct {
	ID        ID        `json:"id"`
	ReviewID  ID        `json:"review_id"`
	ProductID ID        `json:"product_id"`
	UserID    ID        `json:"-"`
	CreatedAt time.Time `json:"created_at"`
}
