package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ProductCategoryHandler serves the categories shoppers filter by.
type ProductCategoryHandler struct {
	categories *usecase.ProductCategoryUsecase
	admin      *usecase.AdminUsecase
}

func NewProductCategoryHandler(categories *usecase.ProductCategoryUsecase, admin *usecase.AdminUsecase) *ProductCategoryHandler {
	return &ProductCategoryHandler{categories: categories, admin: admin}
}

func (h *ProductCategoryHandler) List(c *gin.Context) {
	list, err := h.categories.List(c.Request.Context())
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": list, "message": "categories loaded"})
}

// Save answers PUT /admin/categories: the whole list with the version it was
// read at.
func (h *ProductCategoryHandler) Save(c *gin.Context) {
	var req model.ProductCategoryList
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	list, err := h.admin.SaveCategoriesAs(c.Request.Context(), adminActor(c), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": list, "message": "categories saved"})
}
