package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ContentReportHandler takes users' reports of reviews and questions.
type ContentReportHandler struct {
	reports *usecase.ContentReportUsecase
}

func NewContentReportHandler(reports *usecase.ContentReportUsecase) *ContentReportHandler {
	return &ContentReportHandler{reports: reports}
}

// Create answers POST /reports.
func (h *ContentReportHandler) Create(c *gin.Context) {
	var req model.ContentReportRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	report, err := h.reports.Report(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": report, "message": "report received"})
}
