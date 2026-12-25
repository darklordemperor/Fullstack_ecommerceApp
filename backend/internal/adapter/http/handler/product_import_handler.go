package handler

import (
	"errors"
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/adapter/http/middleware"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type ProductImportHandler struct {
	imports *usecase.ProductImportUsecase
	updates *usecase.ProductUpdateFileUsecase
}

func NewProductImportHandler(
	imports *usecase.ProductImportUsecase,
	updates *usecase.ProductUpdateFileUsecase,
) *ProductImportHandler {
	return &ProductImportHandler{imports: imports, updates: updates}
}

// Export answers the shop's products as a CSV file to edit.
func (h *ProductImportHandler) Export(c *gin.Context) {
	file, err := h.updates.Export(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.Header("Content-Disposition", `attachment; filename="products.csv"`)
	c.Header("Cache-Control", "private, no-store")
	c.Data(http.StatusOK, "text/csv; charset=utf-8", file)
}

// Update checks (dry_run) or saves the prices and stock of an edited file.
func (h *ProductImportHandler) Update(c *gin.Context) {
	req, ok := bindProductFile(c)
	if !ok {
		return
	}
	result, err := h.updates.Apply(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	message := "products updated"
	if result.DryRun {
		middleware.NothingChanged(c)
		message = "file checked"
	}
	c.JSON(http.StatusOK, gin.H{"data": result, "message": message})
}

func bindProductFile(c *gin.Context) (req model.ProductImportRequest, ok bool) {
	if err := c.ShouldBindJSON(&req); err != nil {
		var tooLarge *http.MaxBytesError
		if errors.As(err, &tooLarge) {
			respondError(c, domain.ErrImportTooManyRows)
			return req, false
		}
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return req, false
	}
	return req, true
}

// Import checks (dry_run) or adds the products of a CSV file.
func (h *ProductImportHandler) Import(c *gin.Context) {
	req, ok := bindProductFile(c)
	if !ok {
		return
	}
	result, err := h.imports.Import(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	status, message := http.StatusOK, "file checked"
	if result.Created == 0 {
		middleware.NothingChanged(c)
	}
	if result.Created > 0 {
		status, message = http.StatusCreated, "products created"
	}
	c.JSON(status, gin.H{"data": result, "message": message})
}
