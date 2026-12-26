package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ShopNewsHandler serves the messages shops send to their followers.
type ShopNewsHandler struct {
	news *usecase.ShopNewsUsecase
}

func NewShopNewsHandler(news *usecase.ShopNewsUsecase) *ShopNewsHandler {
	return &ShopNewsHandler{news: news}
}

// Mine answers GET /seller/news.
func (h *ShopNewsHandler) Mine(c *gin.Context) {
	overview, err := h.news.Mine(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": overview, "message": "shop news loaded"})
}

// Send answers POST /seller/news.
func (h *ShopNewsHandler) Send(c *gin.Context) {
	var req model.ShopNewsRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	news, err := h.news.Send(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": news, "message": "shop news sent"})
}

// Remove answers DELETE /seller/news/{id}.
func (h *ShopNewsHandler) Remove(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.news.Remove(c.Request.Context(), c.MustGet("user_id").(model.ID), id); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "shop news removed"})
}

// OfShop answers GET /sellers/{seller}/news.
func (h *ShopNewsHandler) OfShop(c *gin.Context) {
	news, err := h.news.OfShop(c.Request.Context(), c.Param("seller"))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": news, "message": "shop news loaded"})
}
