package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// FlashSaleHandler serves the shopper listing of running flash sales, the
// seller's sale management and the admin list. Admin cancellation is
// AdminHandler.CancelFlashSale.
type FlashSaleHandler struct {
	sales *usecase.FlashSaleUsecase
}

func NewFlashSaleHandler(sales *usecase.FlashSaleUsecase) *FlashSaleHandler {
	return &FlashSaleHandler{sales: sales}
}

// Active lists products on sale now, ending soonest first.
func (h *FlashSaleHandler) Active(c *gin.Context) {
	products, meta, err := h.sales.ActiveProducts(c.Request.Context(), listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": productsView(c, products), "meta": meta, "message": "flash sales loaded"})
}

func (h *FlashSaleHandler) SellerList(c *gin.Context) {
	sales, meta, err := h.sales.SellerSales(c.Request.Context(), c.MustGet("user_id").(model.ID), listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": sales, "meta": meta, "message": "flash sales loaded"})
}

func (h *FlashSaleHandler) SellerCreate(c *gin.Context) {
	var req model.FlashSaleRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	sale, err := h.sales.Create(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": sale, "message": "flash sale scheduled"})
}

func (h *FlashSaleHandler) SellerCancel(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	sale, err := h.sales.SellerCancel(c.Request.Context(), c.MustGet("user_id").(model.ID), id)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": sale, "message": "flash sale cancelled"})
}

// AdminList filters by status: all, scheduled, active, ended or cancelled.
func (h *FlashSaleHandler) AdminList(c *gin.Context) {
	status := c.DefaultQuery("status", "all")
	switch status {
	case "all", model.FlashSaleStatusScheduled, model.FlashSaleStatusActive,
		model.FlashSaleStatusEnded, model.FlashSaleStatusCancelled:
	default:
		httpx.ValidationError(c, map[string]string{"status": "must be all, scheduled, active, ended or cancelled"})
		return
	}
	sales, meta, err := h.sales.AdminSales(c.Request.Context(), status, listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": sales, "meta": meta, "message": "flash sales loaded"})
}
