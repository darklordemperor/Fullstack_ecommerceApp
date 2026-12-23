package handler

import (
	"net/http"

	"ecommerce/backend/internal/application/usecase"
	"github.com/gin-gonic/gin"
)

type SearchSuggestionHandler struct {
	suggestions *usecase.SearchSuggestionUsecase
}

func NewSearchSuggestionHandler(suggestions *usecase.SearchSuggestionUsecase) *SearchSuggestionHandler {
	return &SearchSuggestionHandler{suggestions: suggestions}
}

// Suggest is public and the same for everyone, so it may be cached.
func (h *SearchSuggestionHandler) Suggest(c *gin.Context) {
	result, err := h.suggestions.Suggest(c.Request.Context(), c.Query("q"))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": result, "message": "suggestions loaded"})
}
