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
	language, ok := documentLanguage(c)
	if !ok {
		return
	}
	document, err := h.receipts.CustomerReceipt(
		c.Request.Context(), c.MustGet("user_id").(model.ID), orderID, language,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	sendDocument(c, document)
}

// documentLanguage reads ?lang=en|th, English by default.
func documentLanguage(c *gin.Context) (string, bool) {
	language := c.DefaultQuery("lang", model.ReceiptLanguageEnglish)
	if language != model.ReceiptLanguageEnglish && language != model.ReceiptLanguageThai {
		httpx.ValidationError(c, map[string]string{"lang": "must be en or th"})
		return "", false
	}
	return language, true
}

// sendDocument answers a file to save. Receipts, slips and order files carry
// delivery addresses: never keep them in shared caches.
func sendDocument(c *gin.Context, document *model.ReceiptDocument) {
	c.Header("Content-Disposition", `attachment; filename="`+document.Filename+`"`)
	c.Header("Cache-Control", "private, no-store")
	c.Data(http.StatusOK, document.ContentType, document.Content)
}
