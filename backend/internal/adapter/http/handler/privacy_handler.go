package handler

import (
	"fmt"
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// PrivacyHandler serves the signed-in user's consents and data export.
type PrivacyHandler struct {
	privacy *usecase.PrivacyUsecase
}

func NewPrivacyHandler(privacy *usecase.PrivacyUsecase) *PrivacyHandler {
	return &PrivacyHandler{privacy: privacy}
}

// Consents serves GET /users/me/consents.
func (h *PrivacyHandler) Consents(c *gin.Context) {
	state, err := h.privacy.Consents(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": state, "message": "consents loaded"})
}

// UpdateConsents serves PUT /users/me/consents.
func (h *PrivacyHandler) UpdateConsents(c *gin.Context) {
	var req model.UpdateConsentsRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	state, err := h.privacy.UpdateConsents(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": state, "message": "consents updated"})
}

// Export serves GET /users/me/export. The body is the usual envelope; the
// Content-Disposition header lets a browser save it as a file.
func (h *PrivacyHandler) Export(c *gin.Context) {
	export, err := h.privacy.Export(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.Header("Cache-Control", "no-store")
	c.Header("Content-Disposition", fmt.Sprintf(
		`attachment; filename="personal-data-%s.json"`, export.ExportedAt.Format("2006-01-02"),
	))
	c.JSON(http.StatusOK, gin.H{"data": export, "message": "personal data exported"})
}
