package handler

import (
	"net/http"

	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// PointsHandler serves the customer's loyalty points.
type PointsHandler struct {
	points *usecase.PointsUsecase
}

func NewPointsHandler(points *usecase.PointsUsecase) *PointsHandler {
	return &PointsHandler{points: points}
}

// Get answers GET /users/me/points.
func (h *PointsHandler) Get(c *gin.Context) {
	wallet, err := h.points.Wallet(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": wallet, "message": "points loaded"})
}
