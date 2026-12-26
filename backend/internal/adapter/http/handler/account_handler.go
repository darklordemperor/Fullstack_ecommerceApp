package handler

import (
	"context"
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
	accountCodePattern = regexp.MustCompile(`^[0-9]{6}$`)
	emailPattern       = regexp.MustCompile(`^[^\s@]+@[^\s@]+\.[^\s@]+$`)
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
	if !emailPattern.MatchString(strings.TrimSpace(req.Email)) {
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

func (h *AccountHandler) RequestEmailChange(c *gin.Context) {
	var req model.ChangeEmailRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	fields := map[string]string{}
	email := strings.TrimSpace(req.NewEmail)
	if !emailPattern.MatchString(email) || len(email) > model.MaxEmailLength {
		fields["new_email"] = "valid email is required"
	}
	if req.Password == "" {
		fields["password"] = "password is required"
	}
	if len(fields) > 0 {
		httpx.ValidationError(c, fields)
		return
	}
	switch err := h.accounts.RequestEmailChange(c.Request.Context(), c.MustGet("user_id").(model.ID), req); {
	case errors.Is(err, domain.ErrCurrentPasswordIncorrect):
		httpx.ValidationError(c, map[string]string{"password": "password is incorrect"})
	case errors.Is(err, domain.ErrEmailUnchanged):
		httpx.ValidationError(c, map[string]string{"new_email": err.Error()})
	case err != nil:
		respondError(c, err)
	default:
		c.JSON(http.StatusAccepted, gin.H{"data": nil, "message": "code sent to the new address"})
	}
}

func (h *AccountHandler) ConfirmEmailChange(c *gin.Context) {
	h.redeemCode(c, h.accounts.ConfirmEmailChange, "email changed")
}

func (h *AccountHandler) VerifyEmail(c *gin.Context) {
	h.redeemCode(c, h.accounts.VerifyEmail, "email verified")
}

// redeemCode answers a signed-in user's emailed code with the updated user.
func (h *AccountHandler) redeemCode(
	c *gin.Context,
	redeem func(ctx context.Context, userID model.ID, code string) (*model.User, error),
	message string,
) {
	var req model.VerifyEmailRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if !accountCodePattern.MatchString(strings.TrimSpace(req.Code)) {
		httpx.ValidationError(c, map[string]string{"code": "code must be 6 digits"})
		return
	}
	user, err := redeem(c.Request.Context(), c.MustGet("user_id").(model.ID), req.Code)
	if err != nil {
		if errors.Is(err, domain.ErrInvalidAccountCode) {
			httpx.ValidationError(c, map[string]string{"code": err.Error()})
			return
		}
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": user, "message": message})
}
