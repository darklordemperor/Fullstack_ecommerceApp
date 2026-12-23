package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type ReviewReplyHandler struct{ replies *usecase.ReviewReplyUsecase }

func NewReviewReplyHandler(replies *usecase.ReviewReplyUsecase) *ReviewReplyHandler {
	return &ReviewReplyHandler{replies: replies}
}

// Inbox lists reviews of the seller's products (?status=all or unreplied).
func (h *ReviewReplyHandler) Inbox(c *gin.Context) {
	status := c.DefaultQuery("status", "all")
	if status != "all" && status != "unreplied" {
		httpx.ValidationError(c, map[string]string{"status": "must be all or unreplied"})
		return
	}
	reviews, meta, err := h.replies.Inbox(
		c.Request.Context(), c.MustGet("user_id").(model.ID), status == "unreplied", listPage(c),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": reviews, "meta": meta, "message": "reviews loaded"})
}

func (h *ReviewReplyHandler) Reply(c *gin.Context) {
	reviewID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.ReviewReplyRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.replies.Reply(c.Request.Context(), c.MustGet("user_id").(model.ID), reviewID, req); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "reply saved"})
}

func (h *ReviewReplyHandler) Remove(c *gin.Context) {
	reviewID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.replies.Remove(c.Request.Context(), c.MustGet("user_id").(model.ID), reviewID); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "reply removed"})
}
