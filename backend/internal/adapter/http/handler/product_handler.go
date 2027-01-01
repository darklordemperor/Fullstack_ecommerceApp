package handler

import (
	"context"
	"errors"
	"io"
	"math"
	"net/http"
	"strconv"
	"strings"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type ProductHandler struct {
	products *usecase.ProductUsecase
}

func NewProductHandler(products *usecase.ProductUsecase) *ProductHandler {
	return &ProductHandler{products: products}
}

func (h *ProductHandler) List(c *gin.Context) {
	page := queryInt(c, "page", 1)
	limit := queryInt(c, "limit", 20)
	minPrice, ok := queryMoneySatang(c, "min_price")
	if !ok {
		return
	}
	maxPrice, ok := queryMoneySatang(c, "max_price")
	if !ok {
		return
	}
	if minPrice != nil && maxPrice != nil && *minPrice > *maxPrice {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "min_price must not exceed max_price")
		return
	}
	minRating, ok := queryMinRating(c)
	if !ok {
		return
	}
	products, err := h.products.List(c.Request.Context(), model.ProductQuery{
		Category: c.Query("category"), Search: c.Query("search"), Sort: c.Query("sort"),
		Page: page, Limit: limit, MinPriceSatang: minPrice, MaxPriceSatang: maxPrice, MinRating: minRating,
	})
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": productPageView(c, products), "message": "products loaded"})
}

// queryMinRating reads min_rating, whole stars from 1 to 5; 0 without it.
func queryMinRating(c *gin.Context) (int, bool) {
	raw := strings.TrimSpace(c.Query("min_rating"))
	if raw == "" {
		return 0, true
	}
	stars, err := strconv.Atoi(raw)
	if err != nil || stars < 1 || stars > 5 {
		httpx.ValidationError(c, map[string]string{"min_rating": "must be 1 to 5"})
		return 0, false
	}
	return stars, true
}

func queryMoneySatang(c *gin.Context, key string) (*int64, bool) {
	raw := strings.TrimSpace(c.Query(key))
	if raw == "" {
		return nil, true
	}
	value, err := strconv.ParseFloat(raw, 64)
	if err != nil || value < 0 || value > 1_000_000 {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, key+" must be between 0 and 1,000,000")
		return nil, false
	}
	satang := int64(math.Round(value * 100))
	return &satang, true
}

func (h *ProductHandler) Detail(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid product id")
		return
	}
	product, err := h.products.Get(c.Request.Context(), id)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": product, "message": "product loaded"})
}

func (h *ProductHandler) Create(c *gin.Context) {
	var req model.ProductRequest
	if !bindProduct(c, &req) {
		return
	}
	product, err := h.products.Create(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": product, "message": "product created"})
}

func (h *ProductHandler) Update(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid product id")
		return
	}
	var req model.ProductRequest
	if !bindProduct(c, &req) {
		return
	}
	product, err := h.products.Update(c.Request.Context(), id, c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": product, "message": "product updated"})
}

// Own is a product of the signed-in seller, hidden or not.
func (h *ProductHandler) Own(c *gin.Context) {
	h.respondOwn(c, "product loaded", h.products.Own)
}

// Hide takes a product off the shop without deleting it. The body is
// optional: it can say when the product comes back by itself.
func (h *ProductHandler) Hide(c *gin.Context) {
	var req model.HideProductRequest
	if err := c.ShouldBindJSON(&req); err != nil && !errors.Is(err, io.EOF) {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	h.respondOwn(c, "product hidden", func(ctx context.Context, id, sellerID model.ID) (*model.Product, error) {
		return h.products.Hide(ctx, id, sellerID, req.PublishAt)
	})
}

// ChangeMany answers POST /seller/products/change.
func (h *ProductHandler) ChangeMany(c *gin.Context) {
	var change model.ProductBulkChange
	if err := c.ShouldBindJSON(&change); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	changed, err := h.products.ChangeMany(c.Request.Context(), c.MustGet("user_id").(model.ID), change)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"changed": changed}, "message": "products changed"})
}

// Show puts a hidden product back.
func (h *ProductHandler) Show(c *gin.Context) {
	h.respondOwn(c, "product shown", h.products.Show)
}

// Copy answers POST /seller/products/{id}/copy. The body is optional.
func (h *ProductHandler) Copy(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid product id")
		return
	}
	var req model.CopyProductRequest
	if err := c.ShouldBindJSON(&req); err != nil && !errors.Is(err, io.EOF) {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	product, err := h.products.Copy(c.Request.Context(), id, c.MustGet("user_id").(model.ID), req.Name)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": product, "message": "product copied"})
}

// SetQuantityDiscount answers PUT /seller/products/{id}/quantity-discount.
func (h *ProductHandler) SetQuantityDiscount(c *gin.Context) {
	var discount model.QuantityDiscount
	if err := c.ShouldBindJSON(&discount); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	h.respondOwn(c, "quantity discount saved",
		func(ctx context.Context, id, sellerID model.ID) (*model.Product, error) {
			return h.products.SetQuantityDiscount(ctx, id, sellerID, &discount)
		})
}

// RemoveQuantityDiscount answers DELETE /seller/products/{id}/quantity-discount.
func (h *ProductHandler) RemoveQuantityDiscount(c *gin.Context) {
	h.respondOwn(c, "quantity discount removed",
		func(ctx context.Context, id, sellerID model.ID) (*model.Product, error) {
			return h.products.SetQuantityDiscount(ctx, id, sellerID, nil)
		})
}

func (h *ProductHandler) respondOwn(
	c *gin.Context,
	message string,
	act func(ctx context.Context, id, sellerID model.ID) (*model.Product, error),
) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid product id")
		return
	}
	product, err := act(c.Request.Context(), id, c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": product, "message": message})
}

func (h *ProductHandler) Delete(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid product id")
		return
	}
	if err := h.products.Delete(c.Request.Context(), id, c.MustGet("user_id").(model.ID)); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "product deleted"})
}

// queryInt reads an integer query parameter, falling back to def when it is
// absent or malformed.
func queryInt(c *gin.Context, key string, def int) int {
	if parsed, err := strconv.Atoi(c.Query(key)); err == nil {
		return parsed
	}
	return def
}

// bindProduct decodes and shape-validates a product payload (a delivery
// concern). Business rules live in the usecase.
func bindProduct(c *gin.Context, req *model.ProductRequest) bool {
	if err := c.ShouldBindJSON(req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return false
	}
	if strings.TrimSpace(req.Name) == "" || strings.TrimSpace(req.Description) == "" ||
		(len(req.Variants) == 0 && (req.Price <= 0 || req.Price > 1_000_000 || req.Stock < 0 || req.Stock > 1_000_000)) {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "name, description, and valid base price/stock or variants are required")
		return false
	}
	if req.Images == nil {
		req.Images = []string{}
	}
	if req.Variants == nil {
		req.Variants = []model.ProductVariantRequest{}
	}
	return true
}

// listPage reads the optional page and limit query parameters of a list
// endpoint. The response keeps `data` as the array older clients read and
// adds `meta` beside it.
func listPage(c *gin.Context) model.PageRequest {
	return model.NewPageRequest(queryInt(c, "page", 1), queryInt(c, "limit", model.DefaultListLimit))
}
