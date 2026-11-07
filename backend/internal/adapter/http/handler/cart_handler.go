package handler

import (
	"net/http"
	"strings"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type CartHandler struct {
	cart     *usecase.CartUsecase
	payments *usecase.PaymentUsecase
}

func NewCartHandler(cart *usecase.CartUsecase, payments *usecase.PaymentUsecase) *CartHandler {
	return &CartHandler{cart: cart, payments: payments}
}

func (h *CartHandler) Get(c *gin.Context) {
	cart, err := h.cart.Get(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": cart, "message": "cart loaded"})
}

func (h *CartHandler) Add(c *gin.Context) {
	var req model.CartQuantityRequest
	productID, ok := bindCartQuantity(c, &req)
	if !ok {
		return
	}
	cart, err := h.cart.Add(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
		productID, strings.TrimSpace(req.VariantID), req.Quantity,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": cart, "message": "cart updated"})
}

func (h *CartHandler) Update(c *gin.Context) {
	var req model.CartQuantityRequest
	productID, ok := bindCartQuantity(c, &req)
	if !ok {
		return
	}
	cart, err := h.cart.Update(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
		productID, strings.TrimSpace(req.VariantID), req.Quantity,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": cart, "message": "cart updated"})
}

func (h *CartHandler) Remove(c *gin.Context) {
	productID, err := model.IDFromHex(c.Param("product_id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid product id")
		return
	}
	cart, err := h.cart.Remove(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
		productID, strings.TrimSpace(c.Query("variant_id")),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": cart, "message": "item removed"})
}

func (h *CartHandler) Clear(c *gin.Context) {
	cart, err := h.cart.Clear(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": cart, "message": "cart cleared"})
}

func (h *CartHandler) Checkout(c *gin.Context) {
	idempotencyKey, ok := bindIdempotencyKey(c)
	if !ok {
		return
	}
	selected, coupons, ok := bindCheckoutRequest(c)
	if !ok {
		return
	}
	count, cart, err := h.cart.CheckoutCoupons(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
		selected, idempotencyKey, coupons,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	payment, err := h.payments.Prepare(c.Request.Context(), c.MustGet("user_id").(model.ID), idempotencyKey)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{
		"checkout_id": payment.CheckoutID, "order_ids": payment.OrderIDs,
		"orders_created": count, "cart": cart, "payment": payment,
	}, "message": "checkout prepared"})
}

func (h *CartHandler) BuyNow(c *gin.Context) {
	idempotencyKey, ok := bindIdempotencyKey(c)
	if !ok {
		return
	}
	var req model.CartQuantityRequest
	productID, ok := bindCartQuantity(c, &req)
	if !ok {
		return
	}
	count, err := h.cart.BuyNowCoupons(
		c.Request.Context(), c.MustGet("user_id").(model.ID), productID,
		strings.TrimSpace(req.VariantID), req.Quantity, idempotencyKey,
		model.CouponSelection{
			LegacyCode:   strings.TrimSpace(req.CouponCode),
			SellerCode:   strings.TrimSpace(req.SellerCouponCode),
			PlatformCode: strings.TrimSpace(req.PlatformCouponCode),
		},
	)
	if err != nil {
		respondError(c, err)
		return
	}
	payment, err := h.payments.Prepare(c.Request.Context(), c.MustGet("user_id").(model.ID), idempotencyKey)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{
		"checkout_id": payment.CheckoutID, "order_ids": payment.OrderIDs,
		"orders_created": count, "payment": payment,
	}, "message": "checkout prepared"})
}

func bindIdempotencyKey(c *gin.Context) (string, bool) {
	key := strings.TrimSpace(c.GetHeader("Idempotency-Key"))
	if len(key) < 16 || len(key) > 128 {
		httpx.Error(
			c,
			http.StatusBadRequest,
			httpx.CodeValidation,
			"Idempotency-Key header must contain 16-128 characters",
		)
		return "", false
	}
	return key, true
}

// bindCartQuantity decodes and shape-validates a {product_id, quantity} body,
// returning the parsed product id so callers never re-parse it.
func bindCartQuantity(c *gin.Context, req *model.CartQuantityRequest) (model.ID, bool) {
	if err := c.ShouldBindJSON(req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return model.ID(""), false
	}
	productID, err := model.IDFromHex(req.ProductID)
	if err != nil || req.Quantity < 1 || req.Quantity > 99 {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "valid product_id and quantity 1-99 are required")
		return model.ID(""), false
	}
	return productID, true
}

// bindCheckoutProductIDs parses the optional {product_ids} selection. An empty
// body or empty list means "check out the whole cart" (nil selection).
func bindCheckoutRequest(
	c *gin.Context,
) (map[string]bool, model.CouponSelection, bool) {
	var req model.CartCheckoutRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		if err.Error() == "EOF" {
			return nil, model.CouponSelection{}, true
		}
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return nil, model.CouponSelection{}, false
	}
	coupons := model.CouponSelection{
		LegacyCode:   strings.TrimSpace(req.CouponCode),
		SellerCode:   strings.TrimSpace(req.SellerCouponCode),
		PlatformCode: strings.TrimSpace(req.PlatformCouponCode),
	}
	if len(req.ProductIDs) == 0 && len(req.Lines) == 0 {
		return nil, coupons, true
	}
	selected := make(map[string]bool, len(req.ProductIDs)+len(req.Lines))
	for _, rawID := range req.ProductIDs {
		id, err := model.IDFromHex(rawID)
		if err != nil {
			httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "valid product_ids are required")
			return nil, model.CouponSelection{}, false
		}
		selected[id.Hex()+":*"] = true
	}
	for _, line := range req.Lines {
		id, err := model.IDFromHex(line.ProductID)
		variantID := strings.TrimSpace(line.VariantID)
		if err != nil || len(variantID) > 64 {
			httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "valid checkout lines are required")
			return nil, model.CouponSelection{}, false
		}
		selected[id.Hex()+":"+variantID] = true
	}
	return selected, coupons, true
}
