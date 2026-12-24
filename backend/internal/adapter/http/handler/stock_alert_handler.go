package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// StockAlertHandler serves a seller's low-stock limits.
type StockAlertHandler struct {
	alerts *usecase.StockAlertUsecase
}

func NewStockAlertHandler(alerts *usecase.StockAlertUsecase) *StockAlertHandler {
	return &StockAlertHandler{alerts: alerts}
}

func (h *StockAlertHandler) List(c *gin.Context) {
	alerts, err := h.alerts.List(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": alerts, "message": "stock alerts loaded"})
}

func (h *StockAlertHandler) Set(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req struct {
		Threshold int `json:"threshold"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	alert, err := h.alerts.Set(c.Request.Context(), c.MustGet("user_id").(model.ID), productID, req.Threshold)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": alert, "message": "stock alert saved"})
}

func (h *StockAlertHandler) Remove(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.alerts.Remove(c.Request.Context(), c.MustGet("user_id").(model.ID), productID); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"product_id": productID}, "message": "stock alert removed"})
}
