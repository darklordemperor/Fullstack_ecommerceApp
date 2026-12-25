package handler

import (
	"io"
	"net/http"
	"strings"
	"time"

	"ecommerce/backend/internal/adapter/chatevents"
	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/adapter/http/middleware"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ChatHandler serves customer-shop conversations. Customers use /conversations;
// shops list theirs at /seller/conversations and share the message routes,
// which check that the caller takes part.
type ChatHandler struct {
	chats *usecase.ChatUsecase
	// keepAlive is how often an idle event stream sends a comment, so proxies
	// and clients see it alive; maxStream ends a stream so clients reconnect
	// and access is checked again.
	keepAlive time.Duration
	maxStream time.Duration
	// streams caps each account's open event streams, so one account cannot
	// hold an unbounded number of long-lived connections. Per instance by
	// default; WithStreamSlots shares the cap across instances.
	streams domain.ChatStreamSlots
}

// MaxChatStreamsPerUser is how many event streams one account may hold open
// (an open chat per device needs one).
const MaxChatStreamsPerUser = 5

// MaxChatStreamDuration is how long the server keeps one event stream open
// before the client reconnects.
const MaxChatStreamDuration = 5 * time.Minute

func NewChatHandler(chats *usecase.ChatUsecase) *ChatHandler {
	return &ChatHandler{
		chats: chats, keepAlive: 20 * time.Second, maxStream: MaxChatStreamDuration,
		streams: chatevents.NewLocalSlots(MaxChatStreamsPerUser),
	}
}

// WithStreamSlots replaces the per-instance stream cap, e.g. with one
// shared through Redis.
func (h *ChatHandler) WithStreamSlots(slots domain.ChatStreamSlots) *ChatHandler {
	h.streams = slots
	return h
}

// WithStreamTiming changes the event stream's keep-alive and length (tests).
func (h *ChatHandler) WithStreamTiming(keepAlive, maxStream time.Duration) *ChatHandler {
	h.keepAlive, h.maxStream = keepAlive, maxStream
	return h
}

// Events answers GET /conversations/{id}/events with Server-Sent Events: a
// "changed" event whenever the conversation changes (a new message, a block,
// a removed message). The app then re-reads the newest page, which also
// marks it read. Only participants may listen.
func (h *ChatHandler) Events(c *gin.Context) {
	conversationID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	ctx := c.Request.Context()
	userID := c.MustGet("user_id").(model.ID)
	release, ok := h.streams.Acquire(ctx, middleware.ActorID(c))
	if !ok {
		httpx.Error(c, http.StatusTooManyRequests, httpx.CodeRateLimited, "too many open chat streams; close one and retry")
		return
	}
	defer release()
	events, stop, err := h.chats.Watch(ctx, userID, conversationID)
	if err != nil {
		respondError(c, err)
		return
	}
	defer stop()
	header := c.Writer.Header()
	header.Set("Content-Type", "text/event-stream")
	header.Set("Cache-Control", "no-cache")
	header.Set("Connection", "keep-alive")
	header.Set("X-Accel-Buffering", "no")
	// The server's write timeout bounds ordinary responses; a stream lives
	// up to maxStream, so it lifts the deadline for its own connection.
	_ = http.NewResponseController(c.Writer).SetWriteDeadline(time.Time{})
	c.Status(http.StatusOK)
	send := func(text string) bool {
		if _, err := io.WriteString(c.Writer, text); err != nil {
			return false
		}
		c.Writer.Flush()
		return true
	}
	if !send(": connected\n\n") {
		return
	}
	keepAlive := time.NewTicker(h.keepAlive)
	defer keepAlive.Stop()
	limit := time.NewTimer(h.maxStream)
	defer limit.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-limit.C:
			return
		case _, open := <-events:
			// Closed on server shutdown: end the stream so the server drains.
			if !open || !send("event: changed\ndata: {}\n\n") {
				return
			}
		case <-keepAlive.C:
			if !send(": keepalive\n\n") {
				return
			}
		}
	}
}

func (h *ChatHandler) Start(c *gin.Context) {
	var req model.StartConversationRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	conversation, message, err := h.chats.Start(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{
		"data":    gin.H{"conversation": conversation, "message": message},
		"message": "message sent",
	})
}

func (h *ChatHandler) CustomerConversations(c *gin.Context) {
	h.list(c, model.ChatSideCustomer)
}

func (h *ChatHandler) SellerConversations(c *gin.Context) {
	h.list(c, model.ChatSideSeller)
}

func (h *ChatHandler) list(c *gin.Context, side string) {
	page, err := h.chats.Conversations(c.Request.Context(), c.MustGet("user_id").(model.ID), side, listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page.Items, "meta": page.Meta, "message": "conversations loaded"})
}

func (h *ChatHandler) CustomerUnread(c *gin.Context) {
	h.unread(c, model.ChatSideCustomer)
}

func (h *ChatHandler) SellerUnread(c *gin.Context) {
	h.unread(c, model.ChatSideSeller)
}

func (h *ChatHandler) unread(c *gin.Context, side string) {
	count, err := h.chats.Unread(c.Request.Context(), c.MustGet("user_id").(model.ID), side)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"unread": count}, "message": "unread messages counted"})
}

func (h *ChatHandler) Messages(c *gin.Context) {
	conversationID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var before *model.ID
	if raw := strings.TrimSpace(c.Query("before")); raw != "" {
		id, err := model.IDFromHex(raw)
		if err != nil {
			httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid before message id")
			return
		}
		before = &id
	}
	page, err := h.chats.Messages(c.Request.Context(), c.MustGet("user_id").(model.ID),
		conversationID, before, queryInt(c, "limit", 50))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page, "message": "messages loaded"})
}

func (h *ChatHandler) Send(c *gin.Context) {
	conversationID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.ChatMessageRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	message, err := h.chats.Send(c.Request.Context(), c.MustGet("user_id").(model.ID), conversationID, req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": message, "message": "message sent"})
}

// SendPhoto answers POST /conversations/{id}/photos: the photo as multipart
// field "file" and an optional text as "body".
func (h *ChatHandler) SendPhoto(c *gin.Context) {
	conversationID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	data, ok := readImageUpload(c)
	if !ok {
		return
	}
	message, err := h.chats.SendPhoto(c.Request.Context(), c.MustGet("user_id").(model.ID),
		conversationID, data, c.PostForm("body"))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": message, "message": "photo sent"})
}

// Block answers PUT /conversations/{id}/block: either participant stops
// both sides writing until they unblock.
func (h *ChatHandler) Block(c *gin.Context) {
	h.setBlocked(c, true)
}

// Unblock answers DELETE /conversations/{id}/block; only the side that
// blocked can unblock (403 chat_blocked otherwise).
func (h *ChatHandler) Unblock(c *gin.Context) {
	h.setBlocked(c, false)
}

func (h *ChatHandler) setBlocked(c *gin.Context, blocked bool) {
	conversationID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	userID := c.MustGet("user_id").(model.ID)
	change, message := h.chats.Unblock, "chat unblocked"
	if blocked {
		change, message = h.chats.Block, "chat blocked"
	}
	conversation, err := change(c.Request.Context(), userID, conversationID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": conversation, "message": message})
}
