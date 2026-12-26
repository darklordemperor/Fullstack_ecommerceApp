package handler

import (
	"net/http"
	"strconv"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/application/usecase"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

type EngagementHandler struct {
	engagement *usecase.EngagementUsecase
}

func NewEngagementHandler(engagement *usecase.EngagementUsecase) *EngagementHandler {
	return &EngagementHandler{engagement: engagement}
}

func (h *EngagementHandler) Wishlist(c *gin.Context) {
	products, err := h.engagement.Wishlist(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": productsView(c, products), "message": "wishlist loaded"})
}

func (h *EngagementHandler) WishlistStatus(c *gin.Context) {
	productID, ok := pathObjectID(c, "product_id")
	if !ok {
		return
	}
	wishlisted, err := h.engagement.IsWishlisted(
		c.Request.Context(), c.MustGet("user_id").(model.ID), productID,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"wishlisted": wishlisted}, "message": "wishlist status loaded"})
}

func (h *EngagementHandler) AddWishlist(c *gin.Context) {
	productID, ok := pathObjectID(c, "product_id")
	if !ok {
		return
	}
	if err := h.engagement.AddWishlist(
		c.Request.Context(), c.MustGet("user_id").(model.ID), productID,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"wishlisted": true}, "message": "wishlist updated"})
}

func (h *EngagementHandler) RemoveWishlist(c *gin.Context) {
	productID, ok := pathObjectID(c, "product_id")
	if !ok {
		return
	}
	if err := h.engagement.RemoveWishlist(
		c.Request.Context(), c.MustGet("user_id").(model.ID), productID,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"wishlisted": false}, "message": "wishlist updated"})
}

func (h *EngagementHandler) RecordView(c *gin.Context) {
	productID, ok := pathObjectID(c, "product_id")
	if !ok {
		return
	}
	if err := h.engagement.RecordView(
		c.Request.Context(), c.MustGet("user_id").(model.ID), productID,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "view recorded"})
}

func (h *EngagementHandler) RecentlyViewed(c *gin.Context) {
	products, err := h.engagement.RecentlyViewed(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": productsView(c, products), "message": "recent products loaded"})
}

func (h *EngagementHandler) Reviews(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	query, invalid := reviewQuery(c)
	if len(invalid) > 0 {
		httpx.ValidationError(c, invalid)
		return
	}
	reviews, err := h.engagement.Reviews(c.Request.Context(), productID, query)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": reviews, "message": "reviews loaded"})
}

// reviewQuery reads the order and filters of a review list, with a message for
// every parameter it does not understand.
func reviewQuery(c *gin.Context) (model.ReviewQuery, map[string]string) {
	query := model.ReviewQuery{
		Sort: c.DefaultQuery("sort", model.ReviewSortNewest),
		Page: queryInt(c, "page", 1), Limit: queryInt(c, "limit", 20),
	}
	invalid := map[string]string{}
	if query.Sort != model.ReviewSortNewest && query.Sort != model.ReviewSortHelpful {
		invalid["sort"] = "must be newest or helpful"
	}
	if raw := c.Query("rating"); raw != "" {
		rating, err := strconv.Atoi(raw)
		if err != nil || rating < 1 || rating > 5 {
			invalid["rating"] = "must be a whole number from 1 to 5"
		}
		query.Rating = rating
	}
	switch c.Query("photos") {
	case "", "false":
	case "true":
		query.WithPhotos = true
	default:
		invalid["photos"] = "must be true or false"
	}
	return query, invalid
}

func (h *EngagementHandler) ReviewEligibility(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	eligibility, err := h.engagement.ReviewEligibility(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		productID,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    eligibility,
		"message": "review eligibility loaded",
	})
}

func (h *EngagementHandler) Review(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.ReviewRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.engagement.Review(
		c.Request.Context(), c.MustGet("user_id").(model.ID), productID, req,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "review saved"})
}

// UploadReviewPhoto stores a photo the caller can then attach to their
// review of the product.
func (h *EngagementHandler) UploadReviewPhoto(c *gin.Context) {
	productID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	data, ok := readImageUpload(c)
	if !ok {
		return
	}
	uploaded, err := h.engagement.UploadReviewPhoto(
		c.Request.Context(), c.MustGet("user_id").(model.ID), productID, data,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": uploaded, "message": "review photo uploaded"})
}

type CouponHandler struct {
	coupons *usecase.CouponUsecase
}

func NewCouponHandler(coupons *usecase.CouponUsecase) *CouponHandler {
	return &CouponHandler{coupons: coupons}
}

func (h *CouponHandler) Quote(c *gin.Context) {
	var req model.CouponQuoteRequest
	if err := c.ShouldBindJSON(&req); err != nil ||
		(len(req.Lines) == 0 && req.SubtotalSatang <= 0) {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "code and checkout lines are required")
		return
	}
	quote, err := h.coupons.QuoteRequest(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
		req,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": quote, "message": "coupon is valid"})
}

func (h *CouponHandler) StackQuote(c *gin.Context) {
	var req model.CouponStackQuoteRequest
	if err := c.ShouldBindJSON(&req); err != nil || len(req.Lines) == 0 {
		httpx.Error(
			c,
			http.StatusBadRequest,
			httpx.CodeBadRequest,
			"coupon selection and checkout lines are required",
		)
		return
	}
	quote, err := h.coupons.QuoteStackRequest(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		req,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    quote,
		"message": "coupon stack is valid",
	})
}

func (h *CouponHandler) Create(c *gin.Context) {
	var req model.CouponRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	coupon, err := h.coupons.CreatePlatform(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		req,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": coupon, "message": "coupon created"})
}

func (h *CouponHandler) SellerCreate(c *gin.Context) {
	var req model.CouponRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	coupon, err := h.coupons.CreateSeller(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		req,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": coupon, "message": "seller coupon created"})
}

func (h *CouponHandler) SellerList(c *gin.Context) {
	coupons, meta, err := h.coupons.ListSeller(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		queryInt(c, "page", 1),
		queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    gin.H{"items": coupons, "meta": meta},
		"message": "seller coupons loaded",
	})
}

func (h *CouponHandler) List(c *gin.Context) {
	coupons, meta, err := h.coupons.List(
		c.Request.Context(), queryInt(c, "page", 1), queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"items": coupons, "meta": meta}, "message": "coupons loaded"})
}

func (h *CouponHandler) UpdateStatus(c *gin.Context) {
	couponID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.CouponStatusRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(
			c,
			http.StatusBadRequest,
			httpx.CodeBadRequest,
			"invalid request body",
		)
		return
	}
	coupon, err := h.coupons.UpdateStatus(
		c.Request.Context(), couponID, req.Status,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    coupon,
		"message": "coupon status updated",
	})
}

func (h *CouponHandler) SellerUpdateStatus(c *gin.Context) {
	couponID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.CouponStatusRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(
			c,
			http.StatusBadRequest,
			httpx.CodeBadRequest,
			"invalid request body",
		)
		return
	}
	coupon, err := h.coupons.UpdateSellerStatus(
		c.Request.Context(),
		c.MustGet("user_id").(model.ID),
		couponID,
		req.Status,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{
		"data":    coupon,
		"message": "seller coupon status updated",
	})
}

type NotificationHandler struct {
	notifications *usecase.NotificationUsecase
}

func NewNotificationHandler(notifications *usecase.NotificationUsecase) *NotificationHandler {
	return &NotificationHandler{notifications: notifications}
}

func (h *NotificationHandler) List(c *gin.Context) {
	unreadOnly, _ := strconv.ParseBool(c.DefaultQuery("unread_only", "false"))
	page, err := h.notifications.List(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
		queryInt(c, "page", 1), queryInt(c, "limit", 20), unreadOnly,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": page, "message": "notifications loaded"})
}

func (h *NotificationHandler) MarkRead(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.notifications.MarkRead(
		c.Request.Context(), c.MustGet("user_id").(model.ID), id,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "notification read"})
}

func (h *NotificationHandler) MarkAllRead(c *gin.Context) {
	if err := h.notifications.MarkAllRead(
		c.Request.Context(), c.MustGet("user_id").(model.ID),
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "notifications read"})
}

type SupportHandler struct {
	support *usecase.SupportUsecase
}

func NewSupportHandler(support *usecase.SupportUsecase) *SupportHandler {
	return &SupportHandler{support: support}
}

func (h *SupportHandler) Create(c *gin.Context) {
	var req model.CreateSupportTicketRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	ticket, err := h.support.Create(
		c.Request.Context(), c.MustGet("user_id").(model.ID), req,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": ticket, "message": "support ticket created"})
}

func (h *SupportHandler) CustomerTickets(c *gin.Context) {
	tickets, meta, err := h.support.CustomerTickets(
		c.Request.Context(), c.MustGet("user_id").(model.ID), listPage(c),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": tickets, "meta": meta, "message": "support tickets loaded"})
}

func (h *SupportHandler) CustomerReply(c *gin.Context) {
	ticketID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.SupportMessageRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.support.CustomerReply(
		c.Request.Context(), c.MustGet("user_id").(model.ID), ticketID, req.Message,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "reply added"})
}

// CustomerPhoto takes a photo as multipart field "file" and an optional text
// as "body".
func (h *SupportHandler) CustomerPhoto(c *gin.Context) {
	ticketID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	data, ok := readImageUpload(c)
	if !ok {
		return
	}
	if err := h.support.SendPhoto(c.Request.Context(), c.MustGet("user_id").(model.ID),
		ticketID, data, c.PostForm("body")); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "photo added"})
}

func (h *SupportHandler) AdminTickets(c *gin.Context) {
	tickets, meta, err := h.support.AdminTickets(
		c.Request.Context(), c.Query("status"),
		queryInt(c, "page", 1), queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"items": tickets, "meta": meta}, "message": "support tickets loaded"})
}

func (h *SupportHandler) AdminReply(c *gin.Context) {
	ticketID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.SupportMessageRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.support.AdminReply(
		c.Request.Context(), c.MustGet("user_id").(model.ID), ticketID, req.Message,
	); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "reply added"})
}

func (h *SupportHandler) UpdateStatus(c *gin.Context) {
	ticketID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.SupportStatusRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.support.UpdateStatus(c.Request.Context(), ticketID, req); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "support ticket updated"})
}

type RefundHandler struct {
	refunds *usecase.RefundUsecase
}

func NewRefundHandler(refunds *usecase.RefundUsecase) *RefundHandler {
	return &RefundHandler{refunds: refunds}
}

func (h *RefundHandler) Create(c *gin.Context) {
	orderID, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.CreateRefundRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	refund, err := h.refunds.Create(
		c.Request.Context(), c.MustGet("user_id").(model.ID), orderID, req.Reason,
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusCreated, gin.H{"data": refund, "message": "refund request created"})
}

func (h *RefundHandler) CustomerRequests(c *gin.Context) {
	requests, meta, err := h.refunds.CustomerRequests(
		c.Request.Context(), c.MustGet("user_id").(model.ID), listPage(c),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": requests, "meta": meta, "message": "refund requests loaded"})
}

func (h *RefundHandler) AdminRequests(c *gin.Context) {
	requests, meta, err := h.refunds.AdminRequests(
		c.Request.Context(), c.Query("status"),
		queryInt(c, "page", 1), queryInt(c, "limit", 20),
	)
	if err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": gin.H{"items": requests, "meta": meta}, "message": "refund requests loaded"})
}

func (h *RefundHandler) Resolve(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	var req model.ResolveRefundRequest
	if err := c.ShouldBindJSON(&req); err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid request body")
		return
	}
	if err := h.refunds.Resolve(c.Request.Context(), id, req); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusOK, gin.H{"data": nil, "message": "refund request updated"})
}

func (h *RefundHandler) Reconcile(c *gin.Context) {
	id, ok := pathObjectID(c, "id")
	if !ok {
		return
	}
	if err := h.refunds.RequestProviderReconciliation(c.Request.Context(), id); err != nil {
		respondError(c, err)
		return
	}
	c.JSON(http.StatusAccepted, gin.H{
		"data": nil, "message": "refund reconciliation queued",
	})
}

func pathObjectID(c *gin.Context, name string) (model.ID, bool) {
	id, err := model.IDFromHex(c.Param(name))
	if err != nil {
		httpx.Error(c, http.StatusBadRequest, httpx.CodeBadRequest, "invalid id")
		return model.ID(""), false
	}
	return id, true
}
