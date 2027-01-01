package handler

import (
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type OrderHandler struct {
	orders *usecase.OrderUsecase
}

func NewOrderHandler(orders *usecase.OrderUsecase) *OrderHandler {
	return &OrderHandler{orders: orders}
}

// orderListQuery reads page, limit, search and status. It answers 400 itself
// and reports false when one of them is not valid.
func orderListQuery(c *gin.Context) (model.OrderListQuery, bool) {
	search, ok := listSearch(c)
	if !ok {
		return model.OrderListQuery{}, false
	}
	statuses, ok := model.ParseOrderStatuses(c.Query("status"))
	if !ok {
		httpx.ValidationError(c, map[string]string{"status": "must be order statuses separated by commas"})
		return model.OrderListQuery{}, false
	}
	return model.OrderListQuery{Page: listPage(c), Search: search, Statuses: statuses}, true
}

func (h *OrderHandler) CustomerOrders(c *gin.Context) {
	query, ok := orderListQuery(c)
	if !ok {
		return
	}
	orders, meta, err := h.orders.CustomerOrders(
		c.Request.Context(), c.MustGet("user_id").(model.ID), query,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": ordersView(c, orders, model.OrderCards), "meta": meta, "message": "orders loaded"})
}

func (h *OrderHandler) CustomerOrder(c *gin.Context) {
	orderID, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid order id")
		return
	}
	order, err := h.orders.CustomerOrder(
		c.Request.Context(), c.MustGet("user_id").(model.ID), orderID,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": order, "message": "order loaded"})
}

func (h *OrderHandler) CustomerCheckoutStatus(c *gin.Context) {
	orderID, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid order id")
		return
	}
	status, err := h.orders.CustomerCheckoutStatus(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		orderID,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    status,
		"message": "checkout inventory status loaded",
	})
}

func (h *OrderHandler) UpdateFulfillment(c *gin.Context) {
	orderID, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid order id")
		return
	}
	var req model.FulfillmentRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.orders.UpdateFulfillment(
		c.Request.Context(), c.MustGet("user_id").(model.ID), orderID, req,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"status": req.Status}, "message": "order updated"})
}

// ParcelCarriers lists the carriers whose parcels are followed automatically.
func (h *OrderHandler) ParcelCarriers(c *gin.Context) {
	c.JSON(http.StatusOK, gin.H{"data": h.orders.ParcelCarriers(), "message": "parcel carriers loaded"})
}

// ConfirmReceived marks the customer's shipped order as delivered.
func (h *OrderHandler) ConfirmReceived(c *gin.Context) {
	orderID, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid order id")
		return
	}
	if err := h.orders.ConfirmReceived(c.Request.Context(), c.MustGet("user_id").(model.ID), orderID); err != nil {
		respondError(c, err)
		return
	}
	h.CustomerOrder(c)
}

// ChangeAddress sends the customer's order to another of their addresses.
func (h *OrderHandler) ChangeAddress(c *gin.Context) {
	orderID, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid order id")
		return
	}
	var body struct {
		AddressID string `json:"address_id" binding:"required"`
	}
	if err := c.ShouldBindJSON(&body); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	addressID, err := model.IDFromHex(body.AddressID)
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeValidation, "invalid address id")
		return
	}
	customerID := c.MustGet("user_id").(model.ID)
	if err := h.orders.ChangeAddress(c.Request.Context(), customerID, orderID, addressID); err != nil {
		respondError(c, err)
		return
	}
	h.CustomerOrder(c)
}
