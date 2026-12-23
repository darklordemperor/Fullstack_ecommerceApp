package handler

import (
	"errors"
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type ProductImportHandler struct {
	imports *usecase.ProductImportUsecase
}

func NewProductImportHandler(imports *usecase.ProductImportUsecase) *ProductImportHandler {
	return &ProductImportHandler{imports: imports}
}

// Import checks (dry_run) or adds the products of a CSV file.
func (h *ProductImportHandler) Import(c *gin.Context) {
	var req model.ProductImportRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			respondError(c, domain.ErrImportTooManyRows)
			return
		}
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	result, err := h.imports.Import(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	status, message := http.StatusOK, "file checked"
	if result.Created > 0 {
		status, message = http.StatusCreated, "products created"
	}
	c.JSON(status, gin.H{"data": result, "message": message})
}
