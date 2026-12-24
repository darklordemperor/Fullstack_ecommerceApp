package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// QuickReplyHandler serves a shop's saved chat answers.
type QuickReplyHandler struct {
	replies *usecase.QuickReplyUsecase
}

func NewQuickReplyHandler(replies *usecase.QuickReplyUsecase) *QuickReplyHandler {
	return &QuickReplyHandler{replies: replies}
}

func (h *QuickReplyHandler) List(c *gin.Context) {
	replies, err := h.replies.List(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": replies, "message": "quick replies loaded"})
}

// Save replaces the whole list.
func (h *QuickReplyHandler) Save(c *gin.Context) {
	var req struct {
		Replies []string `json:"replies"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	// A body without the list must not wipe what is saved.
	if req.Replies == nil {
		httpx.ValidationError(c, map[string]string{"replies": "replies is required"})
		return
	}
	replies, err := h.replies.Save(c.Request.Context(), c.MustGet("user_id").(model.ID), req.Replies)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": replies, "message": "quick replies saved"})
}
