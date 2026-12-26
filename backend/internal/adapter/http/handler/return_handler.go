package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ReturnHandler serves returns and exchanges: customers at
// /orders/{id}/returns and /returns, shops at /seller/returns.
type ReturnHandler struct {
	returns *usecase.ReturnUsecase
}

func NewReturnHandler(returns *usecase.ReturnUsecase) *ReturnHandler {
	return &ReturnHandler{returns: returns}
}

func userID(c *gin.Context) model.ID {
	return c.MustGet("user_id").(model.ID)
}

func (h *ReturnHandler) Request(c *gin.Context) {
	orderID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.ReturnRequestCreate
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	request, err := h.returns.Request(c.Request.Context(), userID(c), orderID, req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": request, "message": "return requested"})
}

func (h *ReturnHandler) CustomerList(c *gin.Context) {
	page, err := h.returns.CustomerReturns(c.Request.Context(), userID(c), listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page.Items, "meta": page.Meta, "message": "returns loaded"})
}

// SellerList answers GET /seller/returns; ?status=open lists the ones still
// waiting, oldest first.
func (h *ReturnHandler) SellerList(c *gin.Context) {
	page, err := h.returns.SellerReturns(c.Request.Context(), userID(c), c.Query("status") == "open", listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page.Items, "meta": page.Meta, "message": "returns loaded"})
}

// Restock is POST /seller/returns/{id}/restock.
func (h *ReturnHandler) Restock(c *gin.Context) {
	h.act(c, "return restocked", func(id model.ID) (*model.ReturnRequest, error) {
		return h.returns.Restock(c.Request.Context(), userID(c), id)
	})
}

// AdminList is GET /admin/returns: every shop's returns, open by default.
func (h *ReturnHandler) AdminList(c *gin.Context) {
	page, err := h.returns.AdminReturns(c.Request.Context(), c.Query("status"), listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page.Items, "meta": page.Meta, "message": "returns loaded"})
}

func (h *ReturnHandler) Cancel(c *gin.Context) {
	h.act(c, "return cancelled", func(id model.ID) (*model.ReturnRequest, error) {
		return h.returns.Cancel(c.Request.Context(), userID(c), id)
	})
}

// AddPhoto takes one photo as multipart field "file".
func (h *ReturnHandler) AddPhoto(c *gin.Context) {
	data, ok := readImageUpload(c)
	if !ok {
		return
	}
	h.act(c, "photo added", func(id model.ID) (*model.ReturnRequest, error) {
		return h.returns.AddPhoto(c.Request.Context(), userID(c), id, data)
	})
}

func (h *ReturnHandler) ShipBack(c *gin.Context) {
	var parcel model.ReturnTrackingUpdate
	if !bind(c, &parcel) {
		return
	}
	h.act(c, "return shipped", func(id model.ID) (*model.ReturnRequest, error) {
		return h.returns.ShipBack(c.Request.Context(), userID(c), id, parcel)
	})
}

func (h *ReturnHandler) Approve(c *gin.Context) {
	var decision model.ReturnDecision
	if !bind(c, &decision) {
		return
	}
	h.act(c, "return approved", func(id model.ID) (*model.ReturnRequest, error) {
		return h.returns.Approve(c.Request.Context(), userID(c), id, decision)
	})
}

func (h *ReturnHandler) Reject(c *gin.Context) {
	var decision model.ReturnDecision
	if !bind(c, &decision) {
		return
	}
	h.act(c, "return rejected", func(id model.ID) (*model.ReturnRequest, error) {
		return h.returns.Reject(c.Request.Context(), userID(c), id, decision)
	})
}

func (h *ReturnHandler) Receive(c *gin.Context) {
	h.act(c, "return received", func(id model.ID) (*model.ReturnRequest, error) {
		return h.returns.Receive(c.Request.Context(), userID(c), id)
	})
}

func (h *ReturnHandler) ShipReplacement(c *gin.Context) {
	var parcel model.ReturnTrackingUpdate
	if !bind(c, &parcel) {
		return
	}
	h.act(c, "replacement shipped", func(id model.ID) (*model.ReturnRequest, error) {
		return h.returns.ShipReplacement(c.Request.Context(), userID(c), id, parcel)
	})
}

func (h *ReturnHandler) act(c *gin.Context, message string, run func(model.ID) (*model.ReturnRequest, error)) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	request, err := run(id)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": request, "message": message})
}

func bind(c *gin.Context, target any) bool {
	if err := c.ShouldBindJSON(target); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return false
	}
	return true
}
