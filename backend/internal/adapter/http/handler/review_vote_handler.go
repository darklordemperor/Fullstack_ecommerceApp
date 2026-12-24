package handler

import (
	"net/http"

	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ReviewVoteHandler serves the "helpful" votes on reviews.
type ReviewVoteHandler struct{ votes *usecase.ReviewVoteUsecase }

func NewReviewVoteHandler(votes *usecase.ReviewVoteUsecase) *ReviewVoteHandler {
	return &ReviewVoteHandler{votes: votes}
}

func (h *ReviewVoteHandler) Vote(c *gin.Context) {
	h.change(c, true)
}

func (h *ReviewVoteHandler) Withdraw(c *gin.Context) {
	h.change(c, false)
}

func (h *ReviewVoteHandler) change(c *gin.Context, helpful bool) {
	reviewID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	act := h.votes.Withdraw
	if helpful {
		act = h.votes.Vote
	}
	if err := act(c.Request.Context(), c.MustGet("user_id").(model.ID), reviewID); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"helpful": helpful}, "message": "vote saved"})
}

// Mine lists the ids of the product's reviews the user marked as helpful: the
// review list itself is public and the same for everyone.
func (h *ReviewVoteHandler) Mine(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	ids, err := h.votes.VotedIn(c.Request.Context(), c.MustGet("user_id").(model.ID), productID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": ids, "message": "votes loaded"})
}
