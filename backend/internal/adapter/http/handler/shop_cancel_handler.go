package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ShopCancelHandler lets a shop cancel paid orders it has not shipped.
type ShopCancelHandler struct {
	cancel *usecase.ShopCancelUsecase
}

func NewShopCancelHandler(cancel *usecase.ShopCancelUsecase) *ShopCancelHandler {
	return &ShopCancelHandler{cancel: cancel}
}

// Cancel answers POST /seller/orders/{id}/cancel.
func (h *ShopCancelHandler) Cancel(c *gin.Context) {
	orderID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var request struct {
		Reason string               `json:"reason"`
		Items  []model.OrderLineRef `json:"items" binding:"max=100"`
	}
	if err := c.ShouldBindJSON(&request); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	cancelled, err := h.cancel.Cancel(c.Request.Context(), adminActor(c), orderID, request.Reason, request.Items)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"status": model.OrderStatusCancelled, "order_id": cancelled.Hex()}, "message": "order cancelled"})
}
