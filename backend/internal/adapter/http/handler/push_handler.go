package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/adapter/http/middleware"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// PushHandler registers the signed-in customer's devices for push and
// stores which categories they want pushed.
type PushHandler struct {
	settings *usecase.PushSettingsUsecase
}

func NewPushHandler(settings *usecase.PushSettingsUsecase) *PushHandler {
	return &PushHandler{settings: settings}
}

// RegisterDevice is PUT /users/me/push-tokens.
func (h *PushHandler) RegisterDevice(c *gin.Context) {
	var req model.PushTokenRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	req.SessionID = middleware.SessionID(c)
	if err := h.settings.RegisterDevice(c.Request.Context(), c.MustGet("user_id").(model.ID), req); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "device registered"})
}

// RemoveDevice is DELETE /users/me/push-tokens/{token} (logout).
func (h *PushHandler) RemoveDevice(c *gin.Context) {
	if err := h.settings.RemoveDevice(c.Request.Context(), c.MustGet("user_id").(model.ID), c.Param("token")); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "device removed"})
}

func (h *PushHandler) Preferences(c *gin.Context) {
	prefs, err := h.settings.Preferences(c.Request.Context(), c.MustGet("user_id").(model.ID))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": prefs, "message": "notification preferences loaded"})
}

// SavePreferences replaces the categories. orders, stock_alerts, questions
// and shops are required; wishlist_deals, order_emails, review_reminders,
// shop_news and cart_reminders, added later, keep their stored values when an older app leaves them out.
func (h *PushHandler) SavePreferences(c *gin.Context) {
	var req struct {
		Orders      *bool `json:"orders"`
		StockAlerts *bool `json:"stock_alerts"`
		Questions   *bool `json:"questions"`
		Shops       *bool `json:"shops"`
		// Optional for apps released before they existed.
		WishlistDeals   *bool `json:"wishlist_deals"`
		OrderEmails     *bool `json:"order_emails"`
		ReviewReminders *bool `json:"review_reminders"`
		ShopNews        *bool `json:"shop_news"`
		CartReminders   *bool `json:"cart_reminders"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if req.Orders == nil || req.StockAlerts == nil || req.Questions == nil || req.Shops == nil {
		httpx.ValidationError(c, map[string]string{
			"preferences": "orders, stock_alerts, questions and shops are all required",
		})
		return
	}
	userID := c.MustGet("user_id").(model.ID)
	wishlistDeals, orderEmails, reviewReminders := req.WishlistDeals, req.OrderEmails, req.ReviewReminders
	shopNews, cartReminders := req.ShopNews, req.CartReminders
	if wishlistDeals == nil || orderEmails == nil || reviewReminders == nil || shopNews == nil || cartReminders == nil {
		current, err := h.settings.Preferences(c.Request.Context(), userID)
		if err != nil {
			respondError(c, err)
			return
		}
		if wishlistDeals == nil {
			wishlistDeals = &current.WishlistDeals
		}
		if orderEmails == nil {
			orderEmails = &current.OrderEmails
		}
		if reviewReminders == nil {
			reviewReminders = &current.ReviewReminders
		}
		if shopNews == nil {
			shopNews = &current.ShopNews
		}
		if cartReminders == nil {
			cartReminders = &current.CartReminders
		}
	}
	prefs, err := h.settings.SavePreferences(c.Request.Context(), userID,
		model.NotificationPreferences{
			Orders: *req.Orders, StockAlerts: *req.StockAlerts, Questions: *req.Questions, Shops: *req.Shops,
			WishlistDeals: *wishlistDeals, OrderEmails: *orderEmails, ReviewReminders: *reviewReminders,
			ShopNews: *shopNews, CartReminders: *cartReminders,
		})
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": prefs, "message": "notification preferences saved"})
}
