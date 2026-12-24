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

// AuthHandler is a thin delivery adapter: it decodes the request, validates its
// shape, delegates business rules to the usecase, and maps the result (or a
// domain error) to an HTTP response. It holds no business logic itself.
type AuthHandler struct {
	auth *usecase.AuthUsecase
}

func NewAuthHandler(auth *usecase.AuthUsecase) *AuthHandler {
	return &AuthHandler{auth: auth}
}

func (h *AuthHandler) Register(c *gin.Context) {
	var req model.RegisterRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if errorsMap := validateRegister(req); len(errorsMap) > 0 {
		httpx.ValidationError(c, errorsMap)
		return
	}

	user, err := h.auth.Register(c.Request.Context(), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": user, "message": "user registered successfully"})
}

func (h *AuthHandler) Login(c *gin.Context) {
	var req model.LoginRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}

	tokens, user, err := h.auth.Login(c.Request.Context(), req.Email, req.Password, req.TwoFactorCode, deviceName(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    gin.H{"token": tokens.Access, "refresh_token": tokens.Refresh, "user": user},
		"message": "login successful",
	})
}

// Refresh exchanges a valid refresh token for a new access + refresh pair.
func (h *AuthHandler) Refresh(c *gin.Context) {
	var req struct {
		RefreshToken string `json:"refresh_token"`
	}
	if err := c.ShouldBindJSON(&req); err != nil || strings.TrimSpace(req.RefreshToken) == "" {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "refresh_token is required")
		return
	}
	tokens, user, err := h.auth.Refresh(c.Request.Context(), req.RefreshToken, deviceName(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    gin.H{"token": tokens.Access, "refresh_token": tokens.Refresh, "user": user},
		"message": "token refreshed",
	})
}

// Logout revokes the given refresh token. A missing token is a no-op success so
// the client can always clear local state.
func (h *AuthHandler) Logout(c *gin.Context) {
	var req struct {
		RefreshToken string `json:"refresh_token"`
	}
	_ = c.ShouldBindJSON(&req)
	if strings.TrimSpace(req.RefreshToken) != "" {
		if err := h.auth.Logout(c.Request.Context(), req.RefreshToken); err != nil {
			respondError(c, err)
			return
		}
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "logged out"})
}

// ChangePassword updates the signed-in user's password, signs out every other
// session and returns a fresh token pair for this device. A wrong current
// password is a 400 field error, not a 401: the session itself is still valid,
// and clients treat 401 as "session expired".
func (h *AuthHandler) ChangePassword(c *gin.Context) {
	var req model.ChangePasswordRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	errorsMap := map[string]string{}
	if req.CurrentPassword == "" {
		errorsMap["current_password"] = "current password is required"
	}
	if err := usecase.ValidatePassword(req.NewPassword); err != nil {
		errorsMap["new_password"] = err.Error()
	}
	if len(errorsMap) > 0 {
		httpx.ValidationError(c, errorsMap)
		return
	}

	req.Device = deviceName(c)
	tokens, user, err := h.auth.ChangePassword(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		req,
	)
	switch {
	case errors.Is(err, domain.ErrCurrentPasswordIncorrect):
		httpx.ValidationError(c, map[string]string{"current_password": err.Error()})
		return
	case errors.Is(err, domain.ErrPasswordUnchanged), errors.Is(err, domain.ErrWeakPassword):
		httpx.ValidationError(c, map[string]string{"new_password": err.Error()})
		return
	case err != nil:
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    gin.H{"token": tokens.Access, "refresh_token": tokens.Refresh, "user": user},
		"message": "password changed",
	})
}

func validateRegister(req model.RegisterRequest) map[string]string {
	errorsMap := map[string]string{}
	if strings.TrimSpace(req.Name) == "" {
		errorsMap["name"] = "name is required"
	}
	if strings.TrimSpace(req.Lastname) == "" {
		errorsMap["lastname"] = "lastname is required"
	}
	if req.Age < 18 {
		errorsMap["age"] = "age must be at least 18"
	}
	if strings.TrimSpace(req.Gender) == "" {
		errorsMap["gender"] = "gender is required"
	}
	if strings.TrimSpace(req.Address) == "" {
		errorsMap["address"] = "address is required"
	}
	if !regexp.MustCompile(`^[^\s@]+@[^\s@]+\.[^\s@]+$`).MatchString(strings.TrimSpace(req.Email)) {
		errorsMap["email"] = "valid email is required"
	}
	if err := usecase.ValidatePassword(req.Password); err != nil {
		errorsMap["password"] = err.Error()
	}
	if req.ConfirmPassword == "" {
		errorsMap["confirm_password"] = "confirm password is required"
	} else if req.ConfirmPassword != req.Password {
		errorsMap["confirm_password"] = "passwords must match"
	}
	if !req.AcceptPrivacyPolicy {
		errorsMap["accept_privacy_policy"] = "accept the privacy policy to create an account"
	} else if req.PrivacyPolicyVersion != model.PrivacyPolicyVersion {
		// The client showed an older policy; it must show and accept the current one.
		errorsMap["privacy_policy_version"] = "the privacy policy was updated; review and accept the current version"
	}
	return errorsMap
}
