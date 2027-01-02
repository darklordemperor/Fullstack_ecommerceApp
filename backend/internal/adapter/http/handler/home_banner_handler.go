package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// HomeBannerHandler serves the banners of the home page.
type HomeBannerHandler struct {
	banners *usecase.HomeBannerUsecase
	admin   *usecase.AdminUsecase
}

func NewHomeBannerHandler(banners *usecase.HomeBannerUsecase, admin *usecase.AdminUsecase) *HomeBannerHandler {
	return &HomeBannerHandler{banners: banners, admin: admin}
}

// Showing answers GET /banners, the same for everyone.
func (h *HomeBannerHandler) Showing(c *gin.Context) {
	banners, err := h.banners.Showing(c.Request.Context())
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": banners, "message": "banners loaded"})
}

// Count answers POST /banners/views: totals only, never who.
func (h *HomeBannerHandler) Count(c *gin.Context) {
	var views model.BannerViews
	if err := c.ShouldBindJSON(&views); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.banners.Count(c.Request.Context(), views); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "banner views counted"})
}

// List answers GET /admin/banners: every banner with the list's version.
func (h *HomeBannerHandler) List(c *gin.Context) {
	list, err := h.admin.Banners(c.Request.Context())
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": list, "message": "banners loaded"})
}

// Save answers PUT /admin/banners: the whole list with the version it was
// read at.
func (h *HomeBannerHandler) Save(c *gin.Context) {
	var req model.HomeBannerList
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	list, err := h.admin.SaveBannersAs(c.Request.Context(), adminActor(c), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": list, "message": "banners saved"})
}

// UploadImage answers POST /admin/banners/image.
func (h *HomeBannerHandler) UploadImage(c *gin.Context) {
	data, ok := readImageUpload(c)
	if !ok {
		return
	}
	uploaded, err := h.admin.UploadBannerImage(c.Request.Context(), data)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": uploaded, "message": "image uploaded"})
}
