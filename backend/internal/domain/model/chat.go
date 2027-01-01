package model

import "time"

// Chat limits.
const (
	ChatMessageMaxLength = 1000
	// ChatPreviewLength is how much of the last message a conversation list
	// shows.
	ChatPreviewLength = 120
)

// NotificationTypeChatMessage tells a participant a conversation has new
// messages. It is sent when their unread count goes from zero, not for every
// message, and carries "conversation_id".
const NotificationTypeChatMessage = "chat_message"

// Chat sides.
const (
	ChatSideCustomer = "customer"
	ChatSideSeller   = "seller"
)

// Conversation is the private chat between one customer and one shop. The
// customer starts it; there is at most one per customer and shop.
type Conversation struct {
	ID           ID     `json:"id"`
	CustomerID   ID     `json:"customer_id"`
	CustomerName string `json:"customer_name"`
	SellerID     ID     `json:"seller_id"`
	ShopName     string `json:"shop_name"`
	LastMessage  string `json:"last_message"`
	// LastPhoto is true when the last message is a photo; LastMessage is then
	// its text, if it has any.
	LastPhoto      bool      `json:"last_photo,omitempty"`
	LastSenderSide string    `json:"last_sender_side,omitempty"`
	LastMessageAt  time.Time `json:"last_message_at"`
	CustomerUnread int       `json:"customer_unread"`
	SellerUnread   int       `json:"seller_unread"`
	// BlockedBy is the side (customer or seller) that blocked the
	// conversation; while set, neither side can write in it.
	BlockedBy string    `json:"blocked_by,omitempty"`
	CreatedAt time.Time `json:"created_at"`
	UpdatedAt time.Time `json:"updated_at"`
}

// ChatMessage is one message. ProductID optionally points at the product the
// customer was looking at when they wrote it.
type ChatMessage struct {
	ID             ID     `json:"id"`
	ConversationID ID     `json:"conversation_id"`
	SenderID       ID     `json:"sender_id"`
	SenderSide     string `json:"sender_side"`
	Body           string `json:"body"`
	ProductID      *ID    `json:"product_id,omitempty"`
	// Photo belongs to this message only; its file goes with the message.
	Photo *ReviewPhoto `json:"photo,omitempty"`
	// Automatic is the shop's answer while nobody was there.
	Automatic bool `json:"automatic,omitempty"`
	// Removed is true when an admin removed the message after a report; its
	// body is then empty and its photo gone.
	Removed   bool      `json:"removed,omitempty"`
	CreatedAt time.Time `json:"created_at"`
}

// StartConversationRequest is POST /conversations: the shop to write to, the
// first message and, optionally, the product it is about.
type StartConversationRequest struct {
	SellerID  string `json:"seller_id"`
	ProductID string `json:"product_id"`
	Body      string `json:"body"`
}

// ChatMessageRequest is POST /conversations/{id}/messages.
type ChatMessageRequest struct {
	Body      string `json:"body"`
	ProductID string `json:"product_id"`
}

// ChatMessagePage is a page of messages, oldest first, with a cursor to the
// page before it.
type ChatMessagePage struct {
	Items     []ChatMessage `json:"items"`
	HasBefore bool          `json:"has_before"`
	// BlockedBy repeats the conversation's block, so an open chat learns of
	// one on its next poll.
	BlockedBy string `json:"blocked_by,omitempty"`
}

// ConversationPage is a page of conversations, most recent activity first.
type ConversationPage struct {
	Items []Conversation `json:"items"`
	Meta  PageMeta       `json:"meta"`
}
