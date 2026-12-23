package model

// Length limits of a seller's reply to a review, in characters.
const (
	ReviewReplyMinLength = 2
	ReviewReplyMaxLength = 1000
)

// NotificationTypeReviewReply tells a customer the shop replied to a review.
const NotificationTypeReviewReply = "review_reply"

// ReviewReplyRequest is PUT /seller/reviews/{id}/reply.
type ReviewReplyRequest struct {
	Reply string `json:"reply"`
}

// SellerReviewView is a review with its product's name, for its seller.
type SellerReviewView struct {
	Review
	ProductName string `json:"product_name"`
}
