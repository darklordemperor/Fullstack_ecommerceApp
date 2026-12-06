package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ProductQuestionHandler serves public product questions, the seller inbox
// and the admin moderation list. Admin removal is AdminHandler.DeleteQuestion.
type ProductQuestionHandler struct {
	questions *usecase.ProductQuestionUsecase
}

func NewProductQuestionHandler(questions *usecase.ProductQuestionUsecase) *ProductQuestionHandler {
	return &ProductQuestionHandler{questions: questions}
}

func (h *ProductQuestionHandler) List(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	questions, meta, err := h.questions.ProductQuestions(c.Request.Context(), productID, listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": questions, "meta": meta, "message": "questions loaded"})
}

func (h *ProductQuestionHandler) Ask(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.ProductQuestionRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	question, err := h.questions.Ask(c.Request.Context(), c.MustGet("user_id").(model.ID), productID, req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": question, "message": "question posted"})
}

// SellerInbox lists questions on the seller's products; status=unanswered
// keeps only those still waiting.
func (h *ProductQuestionHandler) SellerInbox(c *gin.Context) {
	status := c.DefaultQuery("status", "all")
	if status != "all" && status != "unanswered" {
		httpx.ValidationError(c, map[string]string{"status": "must be all or unanswered"})
		return
	}
	questions, meta, err := h.questions.SellerInbox(
		c.Request.Context(), c.MustGet("user_id").(model.ID), status == "unanswered", listPage(c),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": questions, "meta": meta, "message": "questions loaded"})
}

func (h *ProductQuestionHandler) Answer(c *gin.Context) {
	questionID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.ProductAnswerRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	question, err := h.questions.Answer(c.Request.Context(), c.MustGet("user_id").(model.ID), questionID, req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": question, "message": "answer saved"})
}

func (h *ProductQuestionHandler) AdminList(c *gin.Context) {
	search, ok := listSearch(c)
	if !ok {
		return
	}
	questions, meta, err := h.questions.AdminQuestions(c.Request.Context(), search, listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": questions, "meta": meta, "message": "questions loaded"})
}
