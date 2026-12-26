package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type SellerProfileHandler struct {
	profiles *usecase.SellerProfileUsecase
}

func NewSellerProfileHandler(
	profiles *usecase.SellerProfileUsecase,
) *SellerProfileHandler {
	return &SellerProfileHandler{profiles: profiles}
}

func (h *SellerProfileHandler) List(c *gin.Context) {
	page, err := h.profiles.List(c.Request.Context(), model.SellerProfileQuery{
		Search: c.Query("search"),
		Sort:   c.Query("sort"),
		Page:   queryInt(c, "page", 1),
		Limit:  queryInt(c, "limit", 20),
	})
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page, "message": "sellers loaded"})
}

func (h *SellerProfileHandler) Profile(c *gin.Context) {
	profile, err := h.profiles.Profile(c.Request.Context(), c.Param("seller"))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": profile, "message": "seller loaded"})
}

func (h *SellerProfileHandler) Products(c *gin.Context) {
	minPrice, ok := queryMoneySatang(c, "min_price")
	if !ok {
		return
	}
	maxPrice, ok := queryMoneySatang(c, "max_price")
	if !ok {
		return
	}
	if minPrice != nil && maxPrice != nil && *minPrice > *maxPrice {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "min_price must not exceed max_price")
		return
	}
	minRating, ok := queryMinRating(c)
	if !ok {
		return
	}
	page, err := h.profiles.Products(
		c.Request.Context(),
		c.Param("seller"),
		model.ProductQuery{
			Category:       c.Query("category"),
			Search:         c.Query("search"),
			Sort:           c.Query("sort"),
			Page:           queryInt(c, "page", 1),
			Limit:          queryInt(c, "limit", 20),
			MinPriceSatang: minPrice,
			MaxPriceSatang: maxPrice,
			MinRating:      minRating,
		},
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": productPageView(c, page), "message": "seller products loaded"})
}

func (h *SellerProfileHandler) Vouchers(c *gin.Context) {
	vouchers, err := h.profiles.Vouchers(
		c.Request.Context(), c.Param("seller"), queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    vouchers,
		"message": "seller vouchers loaded",
	})
}

func (h *SellerProfileHandler) MyProfile(c *gin.Context) {
	profile, err := h.profiles.MyProfile(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": profile, "message": "seller profile loaded"})
}

func (h *SellerProfileHandler) UpdateMine(c *gin.Context) {
	var req model.SellerProfileRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	profile, err := h.profiles.UpdateMine(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		req,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": profile, "message": "seller profile updated"})
}

// SetHoliday closes the seller's shop until its return date.
func (h *SellerProfileHandler) SetHoliday(c *gin.Context) {
	var req model.ShopHolidayRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	profile, err := h.profiles.SetHoliday(c.Request.Context(), c.MustGet("user_id").(model.ID), req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": profile, "message": "shop holiday saved"})
}

// EndHoliday opens the seller's shop again.
func (h *SellerProfileHandler) EndHoliday(c *gin.Context) {
	profile, err := h.profiles.EndHoliday(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": profile, "message": "shop open again"})
}

func (h *SellerProfileHandler) Follow(c *gin.Context) {
	status, err := h.profiles.Follow(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		c.Param("seller"),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": status, "message": "seller followed"})
}

func (h *SellerProfileHandler) Unfollow(c *gin.Context) {
	status, err := h.profiles.Unfollow(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		c.Param("seller"),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": status, "message": "seller unfollowed"})
}

func (h *SellerProfileHandler) FollowStatus(c *gin.Context) {
	status, err := h.profiles.FollowStatus(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		c.Param("seller"),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": status, "message": "follow status loaded"})
}

func (h *SellerProfileHandler) SetNotifications(c *gin.Context) {
	var req model.SellerFollowNotificationRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	status, err := h.profiles.SetNotifications(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		c.Param("seller"),
		req.Enabled,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    status,
		"message": "seller notification preference updated",
	})
}

func (h *SellerProfileHandler) Followed(c *gin.Context) {
	page, err := h.profiles.Followed(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		queryInt(c, "page", 1),
		queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page, "message": "followed sellers loaded"})
}
