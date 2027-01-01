package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ChatAutoReplyHandler serves what a shop answers while it is away.
type ChatAutoReplyHandler struct {
	replies *usecase.ChatAutoReplyUsecase
}

func NewChatAutoReplyHandler(replies *usecase.ChatAutoReplyUsecase) *ChatAutoReplyHandler {
	return &ChatAutoReplyHandler{replies: replies}
}

func (h *ChatAutoReplyHandler) Get(c *gin.Context) {
	reply, err := h.replies.Get(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": reply, "message": "automatic answer loaded"})
}

func (h *ChatAutoReplyHandler) Save(c *gin.Context) {
	var req model.ChatAutoReply
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	reply, err := h.replies.Save(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": reply, "message": "automatic answer saved"})
}
