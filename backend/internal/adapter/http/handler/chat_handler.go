package handler

import (
	"io"
	"net/http"
	"strings"
	"sync"
	"time"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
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
	// streams counts each user's open event streams on this instance, so one
	// account cannot hold an unbounded number of long-lived connections.
	streamsMu     sync.Mutex
	streams       map[model.ID]int
	streamsPerUse int
}

// MaxChatStreamsPerUser is how many event streams one account may hold open
// on one API instance (an open chat per device needs one).
const MaxChatStreamsPerUser = 5

func NewChatHandler(chats *usecase.ChatUsecase) *ChatHandler {
	return &ChatHandler{
		chats: chats, keepAlive: 20 * time.Second, maxStream: 5 * time.Minute,
		streams: map[model.ID]int{}, streamsPerUse: MaxChatStreamsPerUser,
	}
}

// openStream takes one of the user's stream slots; release gives it back.
func (h *ChatHandler) openStream(userID model.ID) (release func(), ok bool) {
	h.streamsMu.Lock()
	defer h.streamsMu.Unlock()
	if h.streams[userID] >= h.streamsPerUse {
		return nil, false
	}
	h.streams[userID]++
	return func() {
		h.streamsMu.Lock()
		defer h.streamsMu.Unlock()
		if h.streams[userID] <= 1 {
			delete(h.streams, userID)
			return
		}
		h.streams[userID]--
	}, true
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
	release, ok := h.openStream(userID)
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
