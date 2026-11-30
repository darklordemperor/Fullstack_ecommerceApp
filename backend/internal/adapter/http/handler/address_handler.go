package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// AddressHandler serves the signed-in customer's address book.
type AddressHandler struct {
	addresses *usecase.AddressUsecase
}

func NewAddressHandler(addresses *usecase.AddressUsecase) *AddressHandler {
	return &AddressHandler{addresses: addresses}
}

func (h *AddressHandler) List(c *gin.Context) {
	book, err := h.addresses.List(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": book, "message": "addresses loaded"})
}

func (h *AddressHandler) Create(c *gin.Context) {
	req, ok := bindAddressRequest(c)
	if !ok {
		return
	}
	address, err := h.addresses.Create(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": address, "message": "address added"})
}

func (h *AddressHandler) Update(c *gin.Context) {
	addressID, ok := bindAddressID(c)
	if !ok {
		return
	}
	req, ok := bindAddressRequest(c)
	if !ok {
		return
	}
	address, err := h.addresses.Update(
		c.Request.Context(), c.MustGet("user_id").(model.ID), addressID, req,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": address, "message": "address updated"})
}

func (h *AddressHandler) Delete(c *gin.Context) {
	addressID, ok := bindAddressID(c)
	if !ok {
		return
	}
	book, err := h.addresses.Delete(c.Request.Context(), c.MustGet("user_id").(model.ID), addressID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": book, "message": "address deleted"})
}

func (h *AddressHandler) SetDefault(c *gin.Context) {
	addressID, ok := bindAddressID(c)
	if !ok {
		return
	}
	book, err := h.addresses.SetDefault(c.Request.Context(), c.MustGet("user_id").(model.ID), addressID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": book, "message": "default address updated"})
}

func bindAddressRequest(c *gin.Context) (model.AddressRequest, bool) {
	var req model.AddressRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return model.AddressRequest{}, false
	}
	req, fields := usecase.NormalizeAddressRequest(req)
	if len(fields) > 0 {
		httpx.ValidationError(c, fields)
		return model.AddressRequest{}, false
	}
	return req, true
}

func bindAddressID(c *gin.Context) (model.ID, bool) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid address id")
		return model.ID(""), false
	}
	return id, true
}
