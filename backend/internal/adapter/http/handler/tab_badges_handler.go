package handler

import (
	"net/http"

	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type TabBadgesHandler struct {
	badges *usecase.TabBadgesUsecase
}

func NewTabBadgesHandler(badges *usecase.TabBadgesUsecase) *TabBadgesHandler {
	return &TabBadgesHandler{badges: badges}
}

func (h *TabBadgesHandler) Get(c *gin.Context) {
	badges, err := h.badges.Get(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": badges, "message": "badges loaded"})
}
