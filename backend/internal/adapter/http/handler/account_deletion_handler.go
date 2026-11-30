package handler

import (
	"errors"
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// AccountDeletionHandler serves DELETE /users/me.
type AccountDeletionHandler struct {
	deletion *usecase.AccountDeletionUsecase
}

func NewAccountDeletionHandler(deletion *usecase.AccountDeletionUsecase) *AccountDeletionHandler {
	return &AccountDeletionHandler{deletion: deletion}
}

// DeleteMe erases the signed-in customer's account after re-checking the
// password. A wrong password is a 400 field error (not 401: the session is
// valid and clients treat 401 as "session expired").
func (h *AccountDeletionHandler) DeleteMe(c *gin.Context) {
	var req model.DeleteAccountRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if req.Password == "" {
		httpx.ValidationError(c, map[string]string{"password": "password is required"})
		return
	}
	err := h.deletion.DeleteAccount(c.Request.Context(), c.MustGet("user_id").(model.ID), req.Password)
	if errors.Is(err, domain.ErrCurrentPasswordIncorrect) {
		httpx.ValidationError(c, map[string]string{"password": "password is incorrect"})
		return
	}
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "account deleted"})
}
