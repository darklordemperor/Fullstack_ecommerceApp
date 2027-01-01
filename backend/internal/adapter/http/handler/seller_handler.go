package handler

import (
	"net/http"
	"time"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type SellerHandler struct {
	seller *usecase.SellerUsecase
}

func (h *SellerHandler) Analytics(c *gin.Context) {
	now := time.Now().UTC()
	from := now.Add(-30 * 24 * time.Hour)
	to := now.Add(time.Second)
	if raw := c.Query("from"); raw != "" {
		parsed, err := time.Parse(time.RFC3339, raw)
		if err != nil {
			httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "from must be RFC3339")
			return
		}
		from = parsed.UTC()
	}
	if raw := c.Query("to"); raw != "" {
		parsed, err := time.Parse(time.RFC3339, raw)
		if err != nil {
			httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "to must be RFC3339")
			return
		}
		to = parsed.UTC()
	}
	if !to.After(from) || to.Sub(from) > 366*24*time.Hour {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "analytics range must be between 1 second and 366 days")
		return
	}
	analytics, err := h.seller.Analytics(
		c.Request.Context(), c.MustGet("user_id").(model.ID), from, to,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": analytics, "message": "seller analytics loaded"})
}

func NewSellerHandler(seller *usecase.SellerUsecase) *SellerHandler {
	return &SellerHandler{seller: seller}
}

func (h *SellerHandler) Products(c *gin.Context) {
	products, meta, err := h.seller.Products(c.Request.Context(), c.MustGet("user_id").(model.ID), listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": products, "meta": meta, "message": "seller products loaded"})
}

func (h *SellerHandler) Orders(c *gin.Context) {
	query, ok := orderListQuery(c)
	if !ok {
		return
	}
	orders, meta, err := h.seller.Orders(c.Request.Context(), c.MustGet("user_id").(model.ID), query)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": ordersView(c, orders, model.ShopOrderCards), "meta": meta, "message": "seller orders loaded"})
}

// StockForecast answers GET /seller/stock-forecast.
func (h *SellerHandler) StockForecast(c *gin.Context) {
	forecasts, meta, err := h.seller.StockForecast(
		c.Request.Context(), c.MustGet("user_id").(model.ID), listPage(c), time.Now(),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": forecasts, "meta": meta, "message": "stock forecast loaded"})
}

func (h *SellerHandler) InventoryMovements(c *gin.Context) {
	page, err := h.seller.InventoryMovements(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		queryInt(c, "page", 1),
		queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    page,
		"message": "inventory movements loaded",
	})
}

func (h *SellerHandler) Stats(c *gin.Context) {
	stats, err := h.seller.Stats(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": stats, "message": "seller stats loaded"})
}
