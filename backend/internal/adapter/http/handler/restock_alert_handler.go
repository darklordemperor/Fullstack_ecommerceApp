package handler

import (
	"context"
	"net/http"

	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// RestockAlertHandler serves back-in-stock subscriptions and seller demand.
type RestockAlertHandler struct {
	alerts *usecase.RestockAlertUsecase
}

func NewRestockAlertHandler(alerts *usecase.RestockAlertUsecase) *RestockAlertHandler {
	return &RestockAlertHandler{alerts: alerts}
}

func (h *RestockAlertHandler) Status(c *gin.Context) {
	h.respond(c, "restock alert loaded", h.alerts.Status)
}

func (h *RestockAlertHandler) Subscribe(c *gin.Context) {
	h.respond(c, "restock alert saved", h.alerts.Subscribe)
}

func (h *RestockAlertHandler) Unsubscribe(c *gin.Context) {
	h.respond(c, "restock alert removed", h.alerts.Unsubscribe)
}

func (h *RestockAlertHandler) respond(
	c *gin.Context,
	message string,
	action func(ctx context.Context, userID, productID model.ID) (*model.RestockAlertStatus, error),
) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	status, err := action(c.Request.Context(), c.MustGet("user_id").(model.ID), productID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": status, "message": message})
}

// SellerDemand lists the signed-in seller's products customers wait for.
func (h *RestockAlertHandler) SellerDemand(c *gin.Context) {
	demand, meta, err := h.alerts.SellerDemand(
		c.Request.Context(), c.MustGet("user_id").(model.ID), listPage(c),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": demand, "meta": meta, "message": "restock demand loaded"})
}
