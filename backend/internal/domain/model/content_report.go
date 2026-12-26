package model

import (
	"strings"
	"time"
	"unicode/utf8"
)

// What can be reported. Reporting a question covers its seller answer too;
// a chat message can be reported only by the other participant.
const (
	ReportTargetReview      = "review"
	ReportTargetQuestion    = "question"
	ReportTargetChatMessage = "chat_message"
	ReportTargetShopNews    = "shop_news"
)

// Why something was reported.
const (
	ReportReasonSpam         = "spam"
	ReportReasonOffensive    = "offensive"
	ReportReasonOffTopic     = "off_topic"
	ReportReasonPersonalInfo = "personal_info"
	ReportReasonOther        = "other"
)

// Where a report stands. Open reports wait for an admin; dismissing keeps
// the content, actioning means it (or a photo of it) was removed.
const (
	ReportStatusOpen      = "open"
	ReportStatusDismissed = "dismissed"
	ReportStatusActioned  = "actioned"
)

// Report note limits: optional, but "other" needs a few words.
const (
	ReportNoteMaxLength      = 500
	ReportOtherNoteMinLength = 10
	// ReportQueueNotes is how many of the latest notes the queue shows.
	ReportQueueNotes = 3
)

// NotificationTypeContentRemoved tells an author an admin removed their
// review, a review photo or their question. It is in-app only (never
// pushed) and carries "product_id", "reason", "target_type" and "removed".
const NotificationTypeContentRemoved = "content_removed"

// What a content_removed notification says was removed (data "removed").
const (
	RemovedReview      = "review"
	RemovedReviewPhoto = "review_photo"
	RemovedReviewReply = "review_reply"
	RemovedQuestion    = "question"
	RemovedChatMessage = "chat_message"
	RemovedShopNews    = "shop_news"
)

// RemovedTitle is the English notification title for what was removed;
// apps word their own from data "removed".
func RemovedTitle(removed string) string {
	switch removed {
	case RemovedReviewPhoto:
		return "A photo was removed from your review"
	case RemovedReviewReply:
		return "Your reply to a review was removed"
	case RemovedQuestion:
		return "Your question was removed"
	case RemovedChatMessage:
		return "A chat message of yours was removed"
	case RemovedShopNews:
		return "A message to your followers was removed"
	default:
		return "Your review was removed"
	}
}

// ReportReasons lists the accepted reasons in display order.
var ReportReasons = []string{
	ReportReasonSpam, ReportReasonOffensive, ReportReasonOffTopic,
	ReportReasonPersonalInfo, ReportReasonOther,
}

// ValidReportReason reports whether reason is one of ReportReasons.
func ValidReportReason(reason string) bool {
	for _, candidate := range ReportReasons {
		if reason == candidate {
			return true
		}
	}
	return false
}

// ValidReportTarget reports whether targetType can be reported.
func ValidReportTarget(targetType string) bool {
	switch targetType {
	case ReportTargetReview, ReportTargetQuestion, ReportTargetChatMessage, ReportTargetShopNews:
		return true
	}
	return false
}

// ContentReport is one user's report of a review or question. A user
// reports an item once; admins dismiss or action every open report of an
// item together.
type ContentReport struct {
	ID         ID         `json:"id"`
	TargetType string     `json:"target_type"`
	TargetID   ID         `json:"target_id"`
	ProductID  ID         `json:"product_id"`
	ReporterID ID         `json:"-"`
	Reason     string     `json:"reason"`
	Note       string     `json:"note,omitempty"`
	Status     string     `json:"status"`
	CreatedAt  time.Time  `json:"created_at"`
	ResolvedAt *time.Time `json:"resolved_at,omitempty"`
	ResolvedBy ID         `json:"-"`
}

// ContentReportRequest is POST /reports.
type ContentReportRequest struct {
	TargetType string `json:"target_type"`
	TargetID   string `json:"target_id"`
	Reason     string `json:"reason"`
	Note       string `json:"note"`
}

// Normalized trims the note.
func (r ContentReportRequest) Normalized() ContentReportRequest {
	r.Note = strings.TrimSpace(r.Note)
	return r
}

// Valid checks the target type, reason and note length; the target itself
// is checked when the report is stored.
func (r ContentReportRequest) Valid() bool {
	note := utf8.RuneCountInString(strings.TrimSpace(r.Note))
	if !ValidReportTarget(r.TargetType) || !ValidReportReason(r.Reason) || note > ReportNoteMaxLength {
		return false
	}
	return r.Reason != ReportReasonOther || note >= ReportOtherNoteMinLength
}

// ReportQueueFilter narrows the admin report queue.
type ReportQueueFilter struct {
	Status     string
	TargetType string
}

// ReportGroup is every report of one item with the given status.
type ReportGroup struct {
	TargetType      string
	TargetID        ID
	ProductID       ID
	Count           int64
	Reasons         map[string]int64
	Notes           []string
	FirstReportedAt time.Time
	LastReportedAt  time.Time
}

// ReportedContent is one row of the admin report queue: the reported item
// as it is now and what reporters said about it.
type ReportedContent struct {
	TargetType  string `json:"target_type"`
	TargetID    ID     `json:"target_id"`
	ProductID   ID     `json:"product_id"`
	ProductName string `json:"product_name"`
	// ContentMissing is true when the item was removed some other way; its
	// text fields are then empty.
	ContentMissing bool   `json:"content_missing"`
	AuthorName     string `json:"author_name"`
	// Title and Rating are set for reviews.
	Title  string `json:"title,omitempty"`
	Rating int    `json:"rating,omitempty"`
	// Text is the review body, the question or the chat message.
	Text string `json:"text"`
	// ConversationID is set for chat messages.
	ConversationID ID `json:"conversation_id,omitempty"`
	// Answer is the seller's answer to a question or reply to a review.
	Answer          string           `json:"answer,omitempty"`
	Photos          []ReviewPhoto    `json:"photos"`
	Status          string           `json:"status"`
	ReportCount     int64            `json:"report_count"`
	Reasons         map[string]int64 `json:"reasons"`
	Notes           []string         `json:"notes"`
	FirstReportedAt time.Time        `json:"first_reported_at"`
	LastReportedAt  time.Time        `json:"last_reported_at"`
}

// ReportReasonLabel is the English wording of a reason, for notifications.
func ReportReasonLabel(reason string) string {
	switch reason {
	case ReportReasonSpam:
		return "spam"
	case ReportReasonOffensive:
		return "offensive content"
	case ReportReasonOffTopic:
		return "off-topic content"
	case ReportReasonPersonalInfo:
		return "personal information"
	default:
		return "our community guidelines"
	}
}
