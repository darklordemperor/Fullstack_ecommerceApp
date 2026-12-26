package handler

import (
	"net/http"

	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type RecommendationHandler struct {
	recommendations *usecase.RecommendationUsecase
}

func NewRecommendationHandler(recommendations *usecase.RecommendationUsecase) *RecommendationHandler {
	return &RecommendationHandler{recommendations: recommendations}
}

// Related is the same for everyone, so it may be cached.
func (h *RecommendationHandler) Related(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	related, err := h.recommendations.Related(c.Request.Context(), productID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": relatedProductsView(c, related), "message": "related products loaded"})
}

// ForUser suggests products to the signed-in user.
func (h *RecommendationHandler) ForUser(c *gin.Context) {
	products, err := h.recommendations.ForUser(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": productsView(c, products), "message": "recommendations loaded"})
}
