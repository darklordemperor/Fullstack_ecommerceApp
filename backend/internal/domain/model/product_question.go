package model

import "time"

// Product question limits.
const (
	ProductQuestionMinLength = 10
	ProductQuestionMaxLength = 500
	ProductAnswerMinLength   = 2
	ProductAnswerMaxLength   = 1000
	// MaxOpenQuestionsPerProduct caps a customer's unanswered questions on
	// one product, so a shopper cannot flood a product page.
	MaxOpenQuestionsPerProduct = 3
)

// Notification types for product questions. Both carry "product_id".
const (
	NotificationTypeProductQuestion  = "product_question"
	NotificationTypeQuestionAnswered = "question_answered"
)

// ProductQuestion is a shopper's public question about a product and the
// seller's answer. Questions are public as soon as they are asked.
type ProductQuestion struct {
	ID           ID         `json:"id"`
	ProductID    ID         `json:"product_id"`
	SellerID     ID         `json:"-"`
	CustomerID   ID         `json:"-"`
	CustomerName string     `json:"customer_name"`
	Question     string     `json:"question"`
	Answer       string     `json:"answer,omitempty"`
	AnsweredAt   *time.Time `json:"answered_at,omitempty"`
	CreatedAt    time.Time  `json:"created_at"`
	UpdatedAt    time.Time  `json:"updated_at"`
}

// ProductQuestionRequest is POST /products/{id}/questions.
type ProductQuestionRequest struct {
	Question string `json:"question"`
}

// ProductAnswerRequest is PUT /seller/questions/{id}/answer.
type ProductAnswerRequest struct {
	Answer string `json:"answer"`
}

// ProductQuestionView is a question with its product's name, for the seller
// inbox and admin moderation lists.
type ProductQuestionView struct {
	ProductQuestion
	ProductName string `json:"product_name"`
}
