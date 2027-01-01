package handler

import (
	"net/http"

	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// WishlistShareHandler serves the links customers share a wishlist by.
type WishlistShareHandler struct {
	shares *usecase.WishlistShareUsecase
}

func NewWishlistShareHandler(shares *usecase.WishlistShareUsecase) *WishlistShareHandler {
	return &WishlistShareHandler{shares: shares}
}

// Get answers GET /users/me/wishlist-share; data is null while it is private.
func (h *WishlistShareHandler) Get(c *gin.Context) {
	share, err := h.shares.Get(c.Request.Context(), c.MustGet("user_id").(model.ID))
	h.respond(c, share, err, "wishlist share loaded")
}

// Start answers PUT /users/me/wishlist-share.
func (h *WishlistShareHandler) Start(c *gin.Context) {
	share, err := h.shares.Start(c.Request.Context(), c.MustGet("user_id").(model.ID))
	h.respond(c, share, err, "wishlist shared")
}

// Stop answers DELETE /users/me/wishlist-share.
func (h *WishlistShareHandler) Stop(c *gin.Context) {
	err := h.shares.Stop(c.Request.Context(), c.MustGet("user_id").(model.ID))
	h.respond(c, nil, err, "wishlist is private")
}

func (h *WishlistShareHandler) respond(c *gin.Context, share *model.WishlistShare, err error, message string) {
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": share, "message": message})
}

// Shared answers GET /wishlists/{code} for anyone with the link. It is never
// kept, so that switching the link off works at once.
func (h *WishlistShareHandler) Shared(c *gin.Context) {
	c.Header("Cache-Control", "private, no-store")
	products, err := h.shares.Products(c.Request.Context(), c.Param("code"))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": model.ProductCards(products), "message": "wishlist loaded"})
}
