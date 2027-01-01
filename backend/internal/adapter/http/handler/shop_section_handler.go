package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ShopSectionHandler serves how a shop arranges the top of its page.
type ShopSectionHandler struct {
	sections *usecase.ShopSectionUsecase
}

func NewShopSectionHandler(sections *usecase.ShopSectionUsecase) *ShopSectionHandler {
	return &ShopSectionHandler{sections: sections}
}

// Mine answers GET /seller/shop-sections.
func (h *ShopSectionHandler) Mine(c *gin.Context) {
	sections, err := h.sections.Mine(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": sections, "message": "shop sections loaded"})
}

// Save answers PUT /seller/shop-sections.
func (h *ShopSectionHandler) Save(c *gin.Context) {
	var req model.ShopSections
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	sections, err := h.sections.Save(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": sections, "message": "shop sections saved"})
}

// OfShop answers GET /sellers/{seller}/sections.
func (h *ShopSectionHandler) OfShop(c *gin.Context) {
	sections, err := h.sections.OfShop(c.Request.Context(), c.Param("seller"))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": sections, "message": "shop sections loaded"})
}
