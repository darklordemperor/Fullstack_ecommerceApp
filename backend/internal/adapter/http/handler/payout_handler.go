package handler

import (
	"net/http"
	"strings"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// PayoutHandler serves the seller's balance, ledger and payout account, and
// the admin's balances, payout history, recording and account reads.
// Recording and account reads are audited through the admin use case.
type PayoutHandler struct {
	payouts *usecase.SellerPayoutUsecase
	admin   *usecase.AdminUsecase
}

func NewPayoutHandler(payouts *usecase.SellerPayoutUsecase, admin *usecase.AdminUsecase) *PayoutHandler {
	return &PayoutHandler{payouts: payouts, admin: admin}
}

func (h *PayoutHandler) SellerSummary(c *gin.Context) {
	summary, err := h.payouts.Summary(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": summary, "message": "payout summary loaded"})
}

func (h *PayoutHandler) SellerLedger(c *gin.Context) {
	entries, meta, err := h.payouts.Ledger(c.Request.Context(), c.MustGet("user_id").(model.ID), listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": entries, "meta": meta, "message": "payout ledger loaded"})
}

// SellerAccount answers data: null until the seller adds an account.
func (h *PayoutHandler) SellerAccount(c *gin.Context) {
	account, err := h.payouts.Account(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": account, "message": "payout account loaded"})
}

func (h *PayoutHandler) SaveSellerAccount(c *gin.Context) {
	var req model.PayoutAccountRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	account, err := h.payouts.SaveAccount(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": account, "message": "payout account saved"})
}

func (h *PayoutHandler) AdminBalances(c *gin.Context) {
	balances, meta, err := h.payouts.AdminBalances(c.Request.Context(), listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": balances, "meta": meta, "message": "payout balances loaded"})
}

// AdminPayouts lists payouts, optionally for one seller_id.
func (h *PayoutHandler) AdminPayouts(c *gin.Context) {
	var sellerID model.ID
	if raw := strings.TrimSpace(c.Query("seller_id")); raw != "" {
		parsed, err := model.IDFromHex(raw)
		if err != nil {
			httpx.ValidationError(c, map[string]string{"seller_id": "must be a seller id"})
			return
		}
		sellerID = parsed
	}
	payouts, meta, err := h.payouts.AdminPayouts(c.Request.Context(), sellerID, listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": payouts, "meta": meta, "message": "payouts loaded"})
}

func (h *PayoutHandler) RecordPayout(c *gin.Context) {
	var req model.PayoutRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	payout, err := h.admin.RecordPayoutAs(c.Request.Context(), adminActor(c), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": payout, "message": "payout recorded"})
}

func (h *PayoutHandler) AdminAccount(c *gin.Context) {
	sellerID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	account, err := h.admin.PayoutAccountAs(c.Request.Context(), adminActor(c), sellerID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": account, "message": "payout account loaded"})
}
