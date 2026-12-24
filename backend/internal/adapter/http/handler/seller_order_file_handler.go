package handler

import (
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// SellerOrderFileHandler serves a shop's order files.
type SellerOrderFileHandler struct {
	files *usecase.SellerOrderFileUsecase
}

func NewSellerOrderFileHandler(files *usecase.SellerOrderFileUsecase) *SellerOrderFileHandler {
	return &SellerOrderFileHandler{files: files}
}

// Export downloads GET /seller/orders/export?from=YYYY-MM-DD&to=YYYY-MM-DD.
func (h *SellerOrderFileHandler) Export(c *gin.Context) {
	document, err := h.files.Export(
		c.Request.Context(), c.MustGet("user_id").(model.ID), c.Query("from"), c.Query("to"),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	sendDocument(c, document)
}

// PackingSlip downloads GET /seller/orders/{id}/packing-slip?lang=en|th.
func (h *SellerOrderFileHandler) PackingSlip(c *gin.Context) {
	orderID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	language, ok := documentLanguage(c)
	if !ok {
		return
	}
	document, err := h.files.PackingSlip(c.Request.Context(), c.MustGet("user_id").(model.ID), orderID, language)
	if err != nil {
		respondError(c, err)
		return
	}
	sendDocument(c, document)
}
