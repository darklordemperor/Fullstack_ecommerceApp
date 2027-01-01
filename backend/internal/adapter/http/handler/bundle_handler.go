package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// BundleHandler serves what shops sell together for less.
type BundleHandler struct {
	bundles *usecase.BundleUsecase
}

func NewBundleHandler(bundles *usecase.BundleUsecase) *BundleHandler {
	return &BundleHandler{bundles: bundles}
}

// Mine answers GET /seller/bundles.
func (h *BundleHandler) Mine(c *gin.Context) {
	bundles, err := h.bundles.Mine(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": bundles, "message": "bundles loaded"})
}

// Create answers POST /seller/bundles.
func (h *BundleHandler) Create(c *gin.Context) {
	var req model.ProductBundleRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	bundle, err := h.bundles.Create(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": bundle, "message": "bundle created"})
}

// Remove answers DELETE /seller/bundles/{id}.
func (h *BundleHandler) Remove(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.bundles.Remove(c.Request.Context(), c.MustGet("user_id").(model.ID), id); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "bundle removed"})
}

// OfProduct answers GET /products/{id}/bundles.
func (h *BundleHandler) OfProduct(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	offers, err := h.bundles.OfProduct(c.Request.Context(), id)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": offers, "message": "bundles loaded"})
}
