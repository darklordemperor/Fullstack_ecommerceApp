package handler

import (
	"context"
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

// BuyAgain puts a past order's products back into the cart.
func (h *CartHandler) BuyAgain(c *gin.Context) {
	orderID, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid order id")
		return
	}
	result, err := h.cart.BuyAgain(c.Request.Context(), c.MustGet("user_id").(model.ID), orderID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": result, "message": "cart updated"})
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

// SaveForLater moves a cart line to the saved list.
func (h *CartHandler) SaveForLater(c *gin.Context) {
	h.moveLine(c, h.cart.SaveForLater, "item saved for later")
}

// MoveToCart puts a saved line back into the cart.
func (h *CartHandler) MoveToCart(c *gin.Context) {
	h.moveLine(c, h.cart.MoveToCart, "item moved to the cart")
}

func (h *CartHandler) moveLine(
	c *gin.Context,
	move func(ctx context.Context, userID, productID model.ID, variantID string) (*model.Cart, error),
	message string,
) {
	var req model.CartLineRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	productID, err := model.IDFromHex(req.ProductID)
	if err != nil {
		httpx.ValidationError(c, map[string]string{"product_id": "product_id must be a valid id"})
		return
	}
	cart, err := move(c.Request.Context(), c.MustGet("user_id").(model.ID), productID, strings.TrimSpace(req.VariantID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": cart, "message": message})
}

// RemoveSaved deletes a saved line.
func (h *CartHandler) RemoveSaved(c *gin.Context) {
	productID, err := model.IDFromHex(c.Param("product_id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid product id")
		return
	}
	cart, err := h.cart.RemoveSaved(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
		productID, strings.TrimSpace(c.Query("variant_id")),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": cart, "message": "saved item removed"})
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
	req, ok := bindCheckoutRequest(c)
	if !ok {
		return
	}
	count, cart, err := h.cart.CheckoutCoupons(
		usecase.WithClientLanguage(c.Request.Context(), c.GetHeader("Accept-Language")), c.MustGet("user_id").(model.ID),
		req.selected, idempotencyKey, req.coupons, req.addressID, req.notes, req.points,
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
	addressID, ok := parseOptionalAddressID(c, req.AddressID)
	if !ok {
		return
	}
	count, err := h.cart.BuyNowCoupons(
		usecase.WithClientLanguage(c.Request.Context(), c.GetHeader("Accept-Language")), c.MustGet("user_id").(model.ID), productID,
		strings.TrimSpace(req.VariantID), req.Quantity, idempotencyKey,
		model.CouponSelection{
			LegacyCode:   strings.TrimSpace(req.CouponCode),
			SellerCode:   strings.TrimSpace(req.SellerCouponCode),
			PlatformCode: strings.TrimSpace(req.PlatformCouponCode),
		},
		addressID, req.Note, req.Points,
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

// parseOptionalAddressID reads an optional address-book entry id. Empty means
// "use the default address".
func parseOptionalAddressID(c *gin.Context, raw string) (model.ID, bool) {
	raw = strings.TrimSpace(raw)
	if raw == "" {
		return model.ID(""), true
	}
	id, err := model.IDFromHex(raw)
	if err != nil {
		httpx.ValidationError(c, map[string]string{"address_id": "address_id must be a valid id"})
		return model.ID(""), false
	}
	return id, true
}

// checkoutInput is a parsed checkout request; a nil selection means the whole
// cart.
type checkoutInput struct {
	selected  map[string]bool
	coupons   model.CouponSelection
	addressID model.ID
	notes     model.OrderNotes
	points    int
}

// bindCheckoutRequest parses the optional line selection, coupons, delivery
// address and notes. An empty body or empty selection means "check out the
// whole cart" (nil selection) to the default address.
func bindCheckoutRequest(c *gin.Context) (checkoutInput, bool) {
	var req model.CartCheckoutRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		if err.Error() == "EOF" {
			return checkoutInput{}, true
		}
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return checkoutInput{}, false
	}
	addressID, ok := parseOptionalAddressID(c, req.AddressID)
	if !ok {
		return checkoutInput{}, false
	}
	input := checkoutInput{
		addressID: addressID,
		points:    req.Points,
		coupons: model.CouponSelection{
			LegacyCode:   strings.TrimSpace(req.CouponCode),
			SellerCode:   strings.TrimSpace(req.SellerCouponCode),
			PlatformCode: strings.TrimSpace(req.PlatformCouponCode),
		},
		notes: make(model.OrderNotes, len(req.Notes)),
	}
	for _, note := range req.Notes {
		id, err := model.IDFromHex(note.SellerID)
		if err != nil || len(req.Notes) > maxCheckoutNotes {
			httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "valid notes are required")
			return checkoutInput{}, false
		}
		input.notes[id] = note.Note
	}
	if len(req.ProductIDs) == 0 && len(req.Lines) == 0 {
		return input, true
	}
	input.selected = make(map[string]bool, len(req.ProductIDs)+len(req.Lines))
	for _, rawID := range req.ProductIDs {
		id, err := model.IDFromHex(rawID)
		if err != nil {
			httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "valid product_ids are required")
			return checkoutInput{}, false
		}
		input.selected[id.Hex()+":*"] = true
	}
	for _, line := range req.Lines {
		id, err := model.IDFromHex(line.ProductID)
		variantID := strings.TrimSpace(line.VariantID)
		if err != nil || len(variantID) > 64 {
			httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "valid checkout lines are required")
			return checkoutInput{}, false
		}
		input.selected[id.Hex()+":"+variantID] = true
	}
	return input, true
}

// maxCheckoutNotes bounds the shops of one checkout that get a note.
const maxCheckoutNotes = 100

// ShippingQuote returns the delivery charges checking out the given lines
// would add, per shop.
func (h *CartHandler) ShippingQuote(c *gin.Context) {
	var req struct {
		Lines []model.CouponQuoteLineRequest `json:"lines"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	quote, err := h.cart.QuoteShipping(c.Request.Context(), req.Lines)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": quote, "message": "shipping quoted"})
}
