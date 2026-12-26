package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/adapter/http/middleware"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// SellerOrderFileHandler serves a shop's order files.
type SellerOrderFileHandler struct {
	files *usecase.SellerOrderFileUsecase
	ship  *usecase.ShipOrdersUsecase
}

func NewSellerOrderFileHandler(
	files *usecase.SellerOrderFileUsecase,
	ship *usecase.ShipOrdersUsecase,
) *SellerOrderFileHandler {
	return &SellerOrderFileHandler{files: files, ship: ship}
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

// Waiting answers GET /seller/orders/to-ship.
func (h *SellerOrderFileHandler) Waiting(c *gin.Context) {
	orders, err := h.ship.Waiting(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": orders, "message": "orders to ship loaded"})
}

// ShipFile downloads GET /seller/orders/ship-file: the orders that wait for a
// parcel, to fill in carriers and numbers.
func (h *SellerOrderFileHandler) ShipFile(c *gin.Context) {
	document, err := h.ship.File(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	sendDocument(c, document)
}

// Ship answers POST /seller/orders/ship.
func (h *SellerOrderFileHandler) Ship(c *gin.Context) {
	var req model.ShipOrdersRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	result, err := h.ship.Ship(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	message := "orders shipped"
	if result.Shipped == 0 {
		middleware.NothingChanged(c)
		message = "parcels checked"
	}
	c.JSON(http.StatusOK, gin.H{"data": result, "message": message})
}
