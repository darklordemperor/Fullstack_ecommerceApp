package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// TwoFactorHandler serves an administrator's two-step sign-in settings.
type TwoFactorHandler struct {
	factors *usecase.TwoFactorUsecase
}

func NewTwoFactorHandler(factors *usecase.TwoFactorUsecase) *TwoFactorHandler {
	return &TwoFactorHandler{factors: factors}
}

func (h *TwoFactorHandler) Status(c *gin.Context) {
	status, err := h.factors.Status(c.Request.Context(), c.MustGet("user_id").(model.ID))
	respondTwoFactor(c, status, "two-step sign-in", err)
}

func (h *TwoFactorHandler) Setup(c *gin.Context) {
	if req, ok := bindTwoFactor(c); ok {
		setup, err := h.factors.Setup(c.Request.Context(), c.MustGet("user_id").(model.ID), req.CurrentPassword)
		respondTwoFactor(c, setup, "enter the key in an authenticator app", err)
	}
}

func (h *TwoFactorHandler) Enable(c *gin.Context) {
	if req, ok := bindTwoFactor(c); ok {
		codes, err := h.factors.Enable(c.Request.Context(), adminActor(c), req.Code)
		respondTwoFactor(c, gin.H{"recovery_codes": codes}, "two-step sign-in is on", err)
	}
}

func (h *TwoFactorHandler) Disable(c *gin.Context) {
	if req, ok := bindTwoFactor(c); ok {
		err := h.factors.Disable(c.Request.Context(), adminActor(c), req.CurrentPassword, req.Code)
		respondTwoFactor(c, model.TwoFactorStatus{}, "two-step sign-in is off", err)
	}
}

func (h *TwoFactorHandler) Reset(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid user id")
		return
	}
	if req, ok := bindTwoFactor(c); ok {
		err := h.factors.Reset(c.Request.Context(), adminActor(c), id, req)
		respondTwoFactor(c, gin.H{"user_id": id.Hex()}, "two-step sign-in was reset", err)
	}
}

func bindTwoFactor(c *gin.Context) (model.TwoFactorRequest, bool) {
	var req model.TwoFactorRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return req, false
	}
	return req, true
}

// respondTwoFactor forbids storing any answer: some hold secrets.
func respondTwoFactor(c *gin.Context, data any, message string, err error) {
	c.Header("Cache-Control", "no-store")
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": data, "message": message})
}
