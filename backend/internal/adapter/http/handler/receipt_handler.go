package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ReceiptHandler serves PDF receipts for a customer's paid orders.
type ReceiptHandler struct {
	receipts *usecase.ReceiptUsecase
}

func NewReceiptHandler(receipts *usecase.ReceiptUsecase) *ReceiptHandler {
	return &ReceiptHandler{receipts: receipts}
}

// CustomerReceipt downloads GET /orders/{id}/receipt?lang=en|th.
func (h *ReceiptHandler) CustomerReceipt(c *gin.Context) {
	orderID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	language := c.DefaultQuery("lang", model.ReceiptLanguageEnglish)
	if language != model.ReceiptLanguageEnglish && language != model.ReceiptLanguageThai {
		httpx.ValidationError(c, map[string]string{"lang": "must be en or th"})
		return
	}
	document, err := h.receipts.CustomerReceipt(
		c.Request.Context(), c.MustGet("user_id").(model.ID), orderID, language,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.Header("Content-Disposition", `attachment; filename="`+document.Filename+`"`)
	// Receipts carry the delivery address: never cache them in shared caches.
	c.Header("Cache-Control", "private, no-store")
	c.Data(http.StatusOK, document.ContentType, document.Content)
}
