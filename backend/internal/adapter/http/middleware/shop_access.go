package middleware

import (
	"context"
	"log/slog"
	"net/http"

	"ecommerce/backend/internal/adapter/http/httpx"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

// ShopStaff tells for which shop an account works and keeps what it did there.
type ShopStaff interface {
	ShopFor(ctx context.Context, user *model.User) (*model.ShopStaff, error)
	ShopForChat(ctx context.Context, userID, conversationID model.ID) (*model.ShopStaff, error)
	Record(ctx context.Context, staff *model.ShopStaff, action, targetID string) error
}

// StaffRoute is what a route asks of staff, and the name under which its use
// goes into the shop's staff log; reads without a name are not logged.
type StaffRoute struct {
	Permission string
	Action     string
}

// StaffRoutes lists every request staff can make for a shop, by method and
// path below /api/v1. A route that is not here is for the owner only, so a
// new one stays closed until someone decides otherwise.
var StaffRoutes = map[string]StaffRoute{
	"POST /products":       {model.StaffProducts, "product_created"},
	"PUT /products/:id":    {model.StaffProducts, "product_updated"},
	"DELETE /products/:id": {model.StaffProducts, "product_deleted"},

	"GET /seller/products":                          {Permission: model.StaffProducts},
	"GET /seller/products/:id":                      {Permission: model.StaffProducts},
	"POST /seller/products/:id/copy":                {model.StaffProducts, "product_copied"},
	"PUT /seller/products/:id/quantity-discount":    {model.StaffProducts, "quantity_discount_changed"},
	"DELETE /seller/products/:id/quantity-discount": {model.StaffProducts, "quantity_discount_changed"},
	"PUT /seller/products/:id/hidden":               {model.StaffProducts, "product_hidden"},
	"DELETE /seller/products/:id/hidden":            {model.StaffProducts, "product_shown"},
	"POST /seller/products/change":                  {model.StaffProducts, "products_changed"},
	"POST /seller/images":                           {Permission: model.StaffProducts},
	"POST /seller/products/import":                  {model.StaffProducts, "products_imported"},
	"GET /seller/products/export":                   {model.StaffProducts, "products_downloaded"},
	"POST /seller/products/update-file":             {model.StaffProducts, "products_file_updated"},
	"GET /seller/inventory-movements":               {Permission: model.StaffProducts},
	"GET /seller/restock-demand":                    {Permission: model.StaffProducts},
	"GET /seller/stock-alerts":                      {Permission: model.StaffProducts},
	"GET /seller/shop-sections":                     {Permission: model.StaffProducts},
	"PUT /seller/shop-sections":                     {model.StaffProducts, "shop_sections_changed"},
	"GET /seller/stock-forecast":                    {Permission: model.StaffProducts},
	"PUT /seller/products/:id/stock-alert":          {model.StaffProducts, "stock_alert_changed"},
	"DELETE /seller/products/:id/stock-alert":       {model.StaffProducts, "stock_alert_changed"},

	"GET /seller/orders":                   {Permission: model.StaffOrders},
	"GET /seller/orders/export":            {model.StaffOrders, "orders_downloaded"},
	"GET /seller/orders/to-ship":           {Permission: model.StaffOrders},
	"GET /seller/orders/ship-file":         {model.StaffOrders, "orders_downloaded"},
	"POST /seller/orders/ship":             {model.StaffOrders, "orders_shipped"},
	"GET /seller/orders/:id/packing-slip":  {model.StaffOrders, "packing_slip_downloaded"},
	"PUT /seller/orders/:id/fulfillment":   {model.StaffOrders, "order_updated"},
	"GET /seller/parcel-carriers":          {Permission: model.StaffOrders},
	"GET /seller/returns":                  {Permission: model.StaffOrders},
	"POST /seller/returns/:id/approve":     {model.StaffOrders, "return_approved"},
	"POST /seller/returns/:id/reject":      {model.StaffOrders, "return_rejected"},
	"POST /seller/returns/:id/received":    {model.StaffOrders, "return_received"},
	"POST /seller/returns/:id/replacement": {model.StaffOrders, "replacement_sent"},
	"POST /seller/returns/:id/restock":     {model.StaffOrders, "return_restocked"},

	"GET /seller/conversations":        {Permission: model.StaffCustomers},
	"GET /seller/conversations/unread": {Permission: model.StaffCustomers},
	"GET /seller/chat-auto-reply":      {Permission: model.StaffCustomers},
	"PUT /seller/chat-auto-reply":      {model.StaffCustomers, "auto_reply_changed"},
	"GET /seller/quick-replies":        {Permission: model.StaffCustomers},
	"PUT /seller/quick-replies":        {model.StaffCustomers, "quick_replies_changed"},
	"GET /seller/questions":            {Permission: model.StaffCustomers},
	"PUT /seller/questions/:id/answer": {model.StaffCustomers, "question_answered"},
	"GET /seller/reviews":              {Permission: model.StaffCustomers},
	"PUT /seller/reviews/:id/reply":    {model.StaffCustomers, "review_replied"},
	"DELETE /seller/reviews/:id/reply": {model.StaffCustomers, "review_reply_removed"},

	"GET /conversations/:id/messages":  {Permission: model.StaffCustomers},
	"GET /conversations/:id/events":    {Permission: model.StaffCustomers},
	"POST /conversations/:id/messages": {model.StaffCustomers, "message_sent"},
	"POST /conversations/:id/photos":   {model.StaffCustomers, "message_sent"},
	"PUT /conversations/:id/block":     {model.StaffCustomers, "chat_blocked"},
	"DELETE /conversations/:id/block":  {model.StaffCustomers, "chat_unblocked"},
}

const (
	staffRoutePrefix = "/api/v1"
	nothingChanged   = "nothing_changed"
)

// NothingChanged keeps a request that only checked something, like a file
// before its import, out of the staff log.
func NothingChanged(c *gin.Context) {
	c.Set(nothingChanged, true)
}

// ActorID is the signed-in account, also while it works for a shop and
// user_id is the shop's.
func ActorID(c *gin.Context) model.ID {
	if actor, ok := c.Get("actor_id"); ok {
		return actor.(model.ID)
	}
	return c.MustGet("user_id").(model.ID)
}

// ShopAccess lets approved sellers through as themselves, and a shop's staff,
// where StaffRoutes and the owner allow it, as the shop.
func ShopAccess(users domain.UserRepository, staff ShopStaff) gin.HandlerFunc {
	return func(c *gin.Context) {
		user, err := users.FindByID(c.Request.Context(), c.MustGet("user_id").(model.ID))
		if err != nil {
			abortLookupFailed(c, err)
			return
		}
		if user == nil || user.Banned {
			abortError(c, http.StatusForbidden, httpx.CodeForbidden, "account is not allowed to perform this action")
			return
		}
		if contains(user.Role, "seller") {
			if user.SellerStatus != "approved" {
				abortError(c, http.StatusForbidden, httpx.CodeForbidden, "seller approval required")
				return
			}
			c.Next()
			return
		}
		shop, err := staff.ShopFor(c.Request.Context(), user)
		if err != nil {
			abortLookupFailed(c, err)
			return
		}
		if shop == nil {
			abortError(c, http.StatusForbidden, httpx.CodeForbidden, "insufficient role")
			return
		}
		actForShop(c, staff, shop)
	}
}

// ShopChatAccess lets staff into the chats of the shop they work for. Everyone
// else goes on as themselves, and the chat decides whether they take part.
func ShopChatAccess(staff ShopStaff) gin.HandlerFunc {
	return func(c *gin.Context) {
		conversationID, err := model.IDFromHex(c.Param("id"))
		if err != nil {
			c.Next()
			return
		}
		shop, err := staff.ShopForChat(c.Request.Context(), c.MustGet("user_id").(model.ID), conversationID)
		if err != nil {
			abortLookupFailed(c, err)
			return
		}
		if shop == nil {
			c.Next()
			return
		}
		actForShop(c, staff, shop)
	}
}

// actForShop runs the request as the shop and logs what it changed.
func actForShop(c *gin.Context, staff ShopStaff, shop *model.ShopStaff) {
	path := c.FullPath()
	if len(path) > len(staffRoutePrefix) {
		path = path[len(staffRoutePrefix):]
	}
	route, known := StaffRoutes[c.Request.Method+" "+path]
	if !known || !shop.May(route.Permission) {
		abortError(c, http.StatusForbidden, httpx.CodeStaffPermission, "the shop's owner has not allowed this")
		return
	}
	c.Set("actor_id", shop.UserID)
	c.Set("user_id", shop.ShopID)
	c.Next()
	if route.Action == "" || c.Writer.Status() >= http.StatusBadRequest || c.GetBool(nothingChanged) {
		return
	}
	// The work is done, even when the app has hung up by now.
	ctx := context.WithoutCancel(c.Request.Context())
	if err := staff.Record(ctx, shop, route.Action, c.Param("id")); err != nil {
		slog.ErrorContext(ctx, "staff activity not recorded",
			"action", route.Action, "shop_id", shop.ShopID.Hex(), "error", err)
	}
}
