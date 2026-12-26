package handler

import (
	"net/http"
	"strings"
	"unicode/utf8"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type AdminHandler struct {
	admin *usecase.AdminUsecase
}

func NewAdminHandler(admin *usecase.AdminUsecase) *AdminHandler {
	return &AdminHandler{admin: admin}
}

func (h *AdminHandler) Stats(c *gin.Context) {
	stats, err := h.admin.Stats(c.Request.Context())
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": stats, "message": "admin stats loaded"})
}

func (h *AdminHandler) Users(c *gin.Context) {
	search, ok := listSearch(c)
	if !ok {
		return
	}
	status, ok := model.ParseUserStatusFilter(c.Query("status"))
	if !ok {
		httpx.ValidationError(c, map[string]string{"status": "must be all, active, banned or admin"})
		return
	}
	users, meta, err := h.admin.Users(
		c.Request.Context(),
		listPage(c),
		model.UserListFilter{Search: search, Status: status},
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": users, "meta": meta, "message": "users loaded"})
}

func (h *AdminHandler) Products(c *gin.Context) {
	search, ok := listSearch(c)
	if !ok {
		return
	}
	products, meta, err := h.admin.Products(c.Request.Context(), listPage(c), search)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": products, "meta": meta, "message": "products loaded"})
}

func (h *AdminHandler) Orders(c *gin.Context) {
	search, ok := listSearch(c)
	if !ok {
		return
	}
	orders, meta, err := h.admin.Orders(c.Request.Context(), listPage(c), search)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": ordersView(c, orders, model.AdminOrderCards), "meta": meta, "message": "orders loaded"})
}

func (h *AdminHandler) OperationsSummary(c *gin.Context) {
	summary, err := h.admin.OperationsSummary(c.Request.Context())
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data": summary, "message": "admin operations summary loaded",
	})
}

func (h *AdminHandler) OperationOrders(c *gin.Context) {
	page, err := h.admin.OrderPage(c.Request.Context(), model.AdminOrderQuery{
		Page:          queryInt(c, "page", 1),
		Limit:         queryInt(c, "limit", 20),
		Status:        c.Query("status"),
		PaymentStatus: c.Query("payment_status"),
	})
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data": page, "message": "admin order operations loaded",
	})
}

func (h *AdminHandler) ReservationIssues(c *gin.Context) {
	page, err := h.admin.ReservationIssues(
		c.Request.Context(),
		queryInt(c, "page", 1),
		queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    page,
		"message": "reservation issues loaded",
	})
}

func (h *AdminHandler) ReconcileReservation(c *gin.Context) {
	checkoutID, err := model.IDFromHex(c.Param("checkout_id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid checkout id")
		return
	}
	outcome, err := h.admin.ReconcileReservationAs(c.Request.Context(), adminActor(c), checkoutID)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    gin.H{"checkout_id": checkoutID.Hex(), "outcome": outcome},
		"message": "reservation reconciled",
	})
}

func (h *AdminHandler) OutboxEvents(c *gin.Context) {
	page, err := h.admin.OutboxEvents(
		c.Request.Context(),
		c.Query("status"),
		model.NewPageRequest(queryInt(c, "page", 1), queryInt(c, "limit", 20)),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page, "message": "outbox events loaded"})
}

func (h *AdminHandler) ReplayOutboxEvent(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid event id")
		return
	}
	if err := h.admin.ReplayOutboxEventAs(c.Request.Context(), adminActor(c), id); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"id": id.Hex(), "status": model.NotificationOutboxPending}, "message": "outbox event queued again"})
}

func (h *AdminHandler) CouponRedemptions(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid coupon id")
		return
	}
	page, err := h.admin.CouponRedemptions(
		c.Request.Context(),
		id,
		c.Query("status"),
		queryInt(c, "page", 1),
		queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data": page, "message": "coupon redemptions loaded",
	})
}

func (h *AdminHandler) AuditLogs(c *gin.Context) {
	page, err := h.admin.AuditPage(
		c.Request.Context(),
		model.AdminAuditQuery{
			Page:      queryInt(c, "page", 1),
			Limit:     queryInt(c, "limit", 25),
			Reference: c.Query("reference"),
		},
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data": page, "message": "admin audit logs loaded",
	})
}

func (h *AdminHandler) CreateAdminAccount(c *gin.Context) {
	var req model.CreateAdminAccountRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	user, err := h.admin.CreateAdminAccount(
		c.Request.Context(),
		adminActor(c),
		req,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{
		"data": user, "message": "admin account created",
	})
}

func (h *AdminHandler) ChangeAdminAccess(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid user id")
		return
	}
	var req model.AdminAccessRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	change, err := h.admin.ChangeAdminAccessAs(c.Request.Context(), adminActor(c), id, req)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": change, "message": "admin access updated"})
}

func (h *AdminHandler) ApproveSeller(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid user id")
		return
	}
	if err := h.admin.ApproveSellerAs(
		c.Request.Context(),
		adminActor(c),
		id,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"user_id": id.Hex()}, "message": "seller approved"})
}

func (h *AdminHandler) SetUserBanned(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid user id")
		return
	}
	var req struct {
		Banned bool `json:"banned"`
	}
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.admin.SetUserBannedAs(
		c.Request.Context(),
		adminActor(c),
		id,
		req.Banned,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"user_id": id.Hex(), "banned": req.Banned}, "message": "user updated"})
}

func (h *AdminHandler) DeleteProduct(c *gin.Context) {
	id, err := model.IDFromHex(c.Param("id"))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid product id")
		return
	}
	if err := h.admin.DeleteProductAs(
		c.Request.Context(),
		adminActor(c),
		id,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "product deleted"})
}

// DeleteQuestion removes a product question (moderation, audited).
func (h *AdminHandler) DeleteQuestion(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.admin.DeleteQuestionAs(c.Request.Context(), adminActor(c), id, c.Query("reason")); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "question deleted"})
}

// DeleteChatMessage answers DELETE /admin/chat-messages/{id}?reason=: the
// reported message is emptied and marked removed, and its author told.
func (h *AdminHandler) DeleteChatMessage(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.admin.RemoveChatMessageAs(c.Request.Context(), adminActor(c), id, c.Query("reason")); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "chat message removed"})
}

// DeleteShopNews answers DELETE /admin/shop-news/{id}.
func (h *AdminHandler) DeleteShopNews(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.admin.RemoveShopNewsAs(c.Request.Context(), adminActor(c), id, c.Query("reason")); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "shop news removed"})
}

func (h *AdminHandler) CancelFlashSale(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.admin.CancelFlashSaleAs(c.Request.Context(), adminActor(c), id); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "flash sale cancelled"})
}

// Reports answers GET /admin/reports (status open, dismissed or actioned;
// type review, question or chat_message): one row per reported item.
func (h *AdminHandler) Reports(c *gin.Context) {
	rows, meta, err := h.admin.ReportQueue(c.Request.Context(), model.ReportQueueFilter{
		Status: c.Query("status"), TargetType: c.Query("type"),
	}, listPage(c))
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": rows, "meta": meta, "message": "reports loaded"})
}

// DismissReports closes an item's open reports and keeps the item.
func (h *AdminHandler) DismissReports(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.admin.DismissReportsAs(c.Request.Context(), adminActor(c), c.Param("type"), id); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "reports dismissed"})
}

// DeleteReview removes a review (audited) and tells its author why.
func (h *AdminHandler) DeleteReview(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.admin.RemoveReviewAs(c.Request.Context(), adminActor(c), id, c.Query("reason")); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "review deleted"})
}

// DeleteReviewPhoto removes one photo (?url=) from a review (audited).
func (h *AdminHandler) DeleteReviewPhoto(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	url := c.Query("url")
	if url == "" {
		httpx.ValidationError(c, map[string]string{"url": "is required"})
		return
	}
	if err := h.admin.RemoveReviewPhotoAs(c.Request.Context(), adminActor(c), id, url, c.Query("reason")); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "review photo removed"})
}

// DeleteReviewReply removes the seller's reply from a review (audited).
func (h *AdminHandler) DeleteReviewReply(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.admin.RemoveReviewReplyAs(c.Request.Context(), adminActor(c), id, c.Query("reason")); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "review reply removed"})
}

func adminActor(c *gin.Context) model.AdminActor {
	return model.AdminActor{
		ID:        c.MustGet("user_id").(model.ID),
		RequestID: c.GetString("request_id"),
		TraceID:   c.GetString("trace_id"),
	}
}

// listSearch reads the optional search of an admin list. A search longer
// than model.MaxListSearchLength characters is a validation error.
func listSearch(c *gin.Context) (string, bool) {
	search := strings.TrimSpace(c.Query("search"))
	if utf8.RuneCountInString(search) > model.MaxListSearchLength {
		httpx.ValidationError(c, map[string]string{"search": "must be at most 100 characters"})
		return "", false
	}
	return search, true
}
