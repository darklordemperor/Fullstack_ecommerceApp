package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ShopStaffHandler serves the owner's staff list and a user's work for a shop.
type ShopStaffHandler struct {
	staff *usecase.ShopStaffUsecase
}

func NewShopStaffHandler(staff *usecase.ShopStaffUsecase) *ShopStaffHandler {
	return &ShopStaffHandler{staff: staff}
}

func (h *ShopStaffHandler) List(c *gin.Context) {
	staff, err := h.staff.List(c.Request.Context(), userID(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": staff, "message": "staff loaded"})
}

func (h *ShopStaffHandler) Invite(c *gin.Context) {
	var req model.ShopStaffInvite
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	staff, err := h.staff.Invite(c.Request.Context(), userID(c), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": staff, "message": "staff invited"})
}

func (h *ShopStaffHandler) SetPermissions(c *gin.Context) {
	var req struct {
		Permissions []string `json:"permissions"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	h.change(c, "permissions saved", func(id model.ID) error {
		return h.staff.SetPermissions(c.Request.Context(), userID(c), id, req.Permissions)
	})
}

func (h *ShopStaffHandler) Remove(c *gin.Context) {
	h.change(c, "staff removed", func(id model.ID) error {
		return h.staff.Remove(c.Request.Context(), userID(c), id)
	})
}

func (h *ShopStaffHandler) Activity(c *gin.Context) {
	activity, meta, err := h.staff.Activity(c.Request.Context(), userID(c), listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": activity, "meta": meta, "message": "staff activity loaded"})
}

func (h *ShopStaffHandler) Mine(c *gin.Context) {
	work, err := h.staff.Mine(c.Request.Context(), userID(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": work, "message": "shop work loaded"})
}

func (h *ShopStaffHandler) Accept(c *gin.Context) {
	h.change(c, "invitation accepted", func(id model.ID) error {
		return h.staff.Accept(c.Request.Context(), userID(c), id)
	})
}

func (h *ShopStaffHandler) Leave(c *gin.Context) {
	h.change(c, "shop left", func(id model.ID) error {
		return h.staff.Leave(c.Request.Context(), userID(c), id)
	})
}

func (h *ShopStaffHandler) change(c *gin.Context, message string, change func(id model.ID) error) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := change(id); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"id": id}, "message": message})
}
