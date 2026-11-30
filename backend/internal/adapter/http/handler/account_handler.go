package handler

import (
	"errors"
	"net/http"
	"regexp"
	"strings"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

var (
	accountCodePattern  = regexp.MustCompile(`^[0-9]{6}$`)
	accountEmailPattern = regexp.MustCompile(`^[^\s@]+@[^\s@]+\.[^\s@]+$`)
)

// AccountHandler serves emailed-code flows: password reset (signed out) and
// email verification (signed in, registered under /users/me so the Flutter
// client still refreshes an expired access token for them).
type AccountHandler struct {
	accounts *usecase.AccountUsecase
}

func NewAccountHandler(accounts *usecase.AccountUsecase) *AccountHandler {
	return &AccountHandler{accounts: accounts}
}

// ForgotPassword always answers 202 for a well-formed email, whether or not an
// account exists, so the endpoint cannot be used to enumerate accounts.
func (h *AccountHandler) ForgotPassword(c *gin.Context) {
	var req model.ForgotPasswordRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if !regexp.MustCompile(`^[^\s@]+@[^\s@]+\.[^\s@]+$`).MatchString(strings.TrimSpace(req.Email)) {
		httpx.ValidationError(c, map[string]string{"email": "valid email is required"})
		return
	}
	if err := h.accounts.RequestPasswordReset(c.Request.Context(), req.Email); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusAccepted, gin.H{
		"data":    nil,
		"message": "if an account uses this email, a reset code has been sent",
	})
}

func (h *AccountHandler) ResetPassword(c *gin.Context) {
	var req model.ResetPasswordRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	fields := map[string]string{}
	if strings.TrimSpace(req.Email) == "" {
		fields["email"] = "email is required"
	}
	if !accountCodePattern.MatchString(strings.TrimSpace(req.Code)) {
		fields["code"] = "code must be 6 digits"
	}
	if err := usecase.ValidatePassword(req.NewPassword); err != nil {
		fields["new_password"] = err.Error()
	}
	if len(fields) > 0 {
		httpx.ValidationError(c, fields)
		return
	}
	if err := h.accounts.ResetPassword(c.Request.Context(), req); err != nil {
		if errors.Is(err, domain.ErrInvalidAccountCode) {
			httpx.ValidationError(c, map[string]string{"code": err.Error()})
			return
		}
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "password reset; sign in with the new password"})
}

func (h *AccountHandler) RequestEmailVerification(c *gin.Context) {
	if err := h.accounts.RequestEmailVerification(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusAccepted, gin.H{"data": nil, "message": "verification code sent"})
}

func (h *AccountHandler) VerifyEmail(c *gin.Context) {
	var req model.VerifyEmailRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if !accountCodePattern.MatchString(strings.TrimSpace(req.Code)) {
		httpx.ValidationError(c, map[string]string{"code": "code must be 6 digits"})
		return
	}
	user, err := h.accounts.VerifyEmail(c.Request.Context(), c.MustGet("user_id").(model.ID), req.Code)
	if err != nil {
		if errors.Is(err, domain.ErrInvalidAccountCode) {
			httpx.ValidationError(c, map[string]string{"code": err.Error()})
			return
		}
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": user, "message": "email verified"})
}
