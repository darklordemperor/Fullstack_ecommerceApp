package handler

import (
	"errors"
	"io"
	"net/http"
	"strings"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type PaymentHandler struct {
	payments *usecase.PaymentUsecase
}

func NewPaymentHandler(payments *usecase.PaymentUsecase) *PaymentHandler {
	return &PaymentHandler{payments: payments}
}

func (h *PaymentHandler) ConfirmMock(c *gin.Context) {
	var req struct {
		Reference string `json:"reference"`
	}
	if err := c.ShouldBindJSON(&req); err != nil || strings.TrimSpace(req.Reference) == "" {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "payment reference is required")
		return
	}
	if err := h.payments.ConfirmMock(
		c.Request.Context(), c.MustGet("user_id").(model.ID), req.Reference,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"status": "paid"}, "message": "mock payment confirmed"})
}

func (h *PaymentHandler) StripeWebhook(c *gin.Context) {
	payload, err := io.ReadAll(io.LimitReader(c.Request.Body, 1<<20))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid webhook body")
		return
	}
	if err := h.payments.HandleWebhook(
		c.Request.Context(), payload, c.GetHeader("Stripe-Signature"),
	); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid payment webhook")
		return
	}
	c.Status(http.StatusOK)
}

// RetryOrderPayment returns the payment session of an owned unpaid order so
// the customer can pay again before its stock reservation expires.
func (h *PaymentHandler) RetryOrderPayment(c *gin.Context) {
	orderID, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid order id")
		return
	}
	payment, err := h.payments.PrepareOrder(
		c.Request.Context(), c.MustGet("user_id").(model.ID), orderID,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{
		"checkout_id": payment.CheckoutID, "order_ids": payment.OrderIDs,
		"payment": payment,
	}, "message": "payment prepared"})
}

// CancelOrder cancels an owned unpaid order together with the other orders
// of its checkout and releases their reserved stock. The body, with the
// customer's reason, is optional: older apps send none.
func (h *PaymentHandler) CancelOrder(c *gin.Context) {
	orderID, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid order id")
		return
	}
	var request struct {
		Reason string `json:"reason"`
	}
	if err := c.ShouldBindJSON(&request); err != nil && !errors.Is(err, io.EOF) {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid request body")
		return
	}
	cancelled, err := h.payments.CancelOrder(
		c.Request.Context(), c.MustGet("user_id").(model.ID), orderID, request.Reason,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    gin.H{"cancelled_order_ids": cancelled},
		"message": "order cancelled",
	})
}
