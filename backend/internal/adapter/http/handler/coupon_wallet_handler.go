package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// CouponWalletHandler serves the signed-in customer's saved vouchers.
type CouponWalletHandler struct {
	wallet *usecase.CouponWalletUsecase
}

func NewCouponWalletHandler(wallet *usecase.CouponWalletUsecase) *CouponWalletHandler {
	return &CouponWalletHandler{wallet: wallet}
}

func (h *CouponWalletHandler) List(c *gin.Context) {
	vouchers, err := h.wallet.List(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": vouchers, "message": "vouchers loaded"})
}

func (h *CouponWalletHandler) Save(c *gin.Context) {
	h.change(c, true, "voucher saved")
}

func (h *CouponWalletHandler) Remove(c *gin.Context) {
	h.change(c, false, "voucher removed")
}

func (h *CouponWalletHandler) change(c *gin.Context, save bool, message string) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid voucher id")
		return
	}
	userID := c.MustGet("user_id").(model.ID)
	if save {
		err = h.wallet.Save(c.Request.Context(), userID, id)
	} else {
		err = h.wallet.Remove(c.Request.Context(), userID, id)
	}
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": message})
}

// Suggest answers null when no saved voucher fits the products.
func (h *CouponWalletHandler) Suggest(c *gin.Context) {
	var req struct {
		Lines []model.CouponQuoteLineRequest `json:"lines"`
	}
	if err := c.ShouldBindJSON(&req); err != nil || len(req.Lines) == 0 {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "checkout lines are required")
		return
	}
	suggestion, err := h.wallet.Suggest(c.Request.Context(), c.MustGet("user_id").(model.ID), req.Lines)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": suggestion, "message": "voucher suggestion"})
}
