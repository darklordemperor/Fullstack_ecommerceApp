//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

// TestReturnsAndExchanges walks a refund return to its refund request and
// an exchange to its replacement, with the refusals along the way.
func TestReturnsAndExchanges(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	outsider := login(t, server, testCustomerEmail, testPassword)
	const email = "returns.customer@example.com"
	registerCustomer(t, server, email)
	customer := login(t, server, email, testPassword)

	refundOrder := deliveredOrder(t, server, seller, customer, "return-refund", 150)
	exchangeOrder := deliveredOrder(t, server, seller, customer, "return-exchange", 90)
	request := func(orderID model.ID, body map[string]any) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/orders/"+orderID.Hex()+"/returns", customer.Token, "", body)
	}
	decode := func(response apiResponse) model.ReturnRequest {
		t.Helper()
		var out model.ReturnRequest
		decodeJSON(t, response.Data, &out)
		return out
	}

	// Refusals: bad body, someone else's order.
	requireError(t, request(refundOrder, map[string]any{"kind": "swap", "reason": "damaged"}),
		http.StatusBadRequest, "invalid_return")
	requireError(t, request(refundOrder, map[string]any{"kind": "refund", "reason": "other", "note": "short"}),
		http.StatusBadRequest, "invalid_return")
	requireError(t, server.request(t, http.MethodPost, "/api/v1/orders/"+refundOrder.Hex()+"/returns",
		outsider.Token, "", map[string]any{"kind": "refund", "reason": "damaged"}), http.StatusNotFound, "not_found")

	created := request(refundOrder, map[string]any{"kind": "refund", "reason": "damaged", "note": "Cracked lid"})
	requireSuccess(t, created, http.StatusCreated)
	refundReturn := decode(created)
	if refundReturn.Status != model.ReturnStatusRequested || refundReturn.ShopName == "" {
		t.Fatalf("created return = %+v", refundReturn)
	}
	requireError(t, request(refundOrder, map[string]any{"kind": "exchange", "reason": "damaged"}),
		http.StatusConflict, "return_exists")

	path := func(scope string, id model.ID, action string) string {
		return "/api/v1/" + scope + id.Hex() + "/" + action
	}
	sellerAct := func(id model.ID, action string, body map[string]any) apiResponse {
		return server.request(t, http.MethodPost, path("seller/returns/", id, action), seller.Token, "", body)
	}
	customerAct := func(id model.ID, action string, body map[string]any) apiResponse {
		return server.request(t, http.MethodPost, path("returns/", id, action), customer.Token, "", body)
	}

	// Steps out of order and other people's returns are refused.
	requireError(t, customerAct(refundReturn.ID, "shipped", map[string]any{"carrier": "Kerry", "tracking": "K1"}),
		http.StatusConflict, "return_state_changed")
	requireError(t, sellerAct(refundReturn.ID, "received", nil), http.StatusConflict, "return_state_changed")
	requireError(t, sellerAct(refundReturn.ID, "reject", map[string]any{"note": "no"}), http.StatusBadRequest, "invalid_return")
	requireError(t, server.request(t, http.MethodPost, path("returns/", refundReturn.ID, "cancel"),
		outsider.Token, "", nil), http.StatusNotFound, "not_found")

	// The customer cannot delete the account while a return is open.
	requireError(t, server.request(t, http.MethodDelete, "/api/v1/users/me", customer.Token, "",
		map[string]any{"password": testPassword}), http.StatusConflict, "account_has_open_activity")

	// Refund path: approve, ship back, receive -> a refund request for the order.
	approved := sellerAct(refundReturn.ID, "approve", map[string]any{"note": "Send to 1 Shop Road, Bangkok"})
	requireSuccess(t, approved, http.StatusOK)
	if decode(approved).SellerNote != "Send to 1 Shop Road, Bangkok" {
		t.Fatalf("approved return = %+v", decode(approved))
	}
	requireError(t, sellerAct(refundReturn.ID, "approve", nil), http.StatusConflict, "return_state_changed")
	requireSuccess(t, customerAct(refundReturn.ID, "shipped", map[string]any{"carrier": "Kerry", "tracking": "KER-R1"}),
		http.StatusOK)
	received := sellerAct(refundReturn.ID, "received", nil)
	requireSuccess(t, received, http.StatusOK)
	done := decode(received)
	if done.Status != model.ReturnStatusRefundRequested || done.RefundRequestID == nil {
		t.Fatalf("received refund return = %+v", done)
	}
	var refund struct {
		OrderID      model.ID `bson:"order_id"`
		AmountSatang int64    `bson:"amount_satang"`
	}
	if err := server.database.Collection("refund_requests").FindOne(t.Context(),
		bson.M{"_id": *done.RefundRequestID}).Decode(&refund); err != nil {
		t.Fatalf("refund request: %v", err)
	}
	if refund.OrderID != refundOrder || refund.AmountSatang != done.OrderTotalSatang {
		t.Fatalf("refund = %+v, want the whole order %d", refund, done.OrderTotalSatang)
	}

	// The shop puts the received refund return back into stock, once: the
	// product's stock goes up by the order's quantity and the inventory ledger
	// books one restocked movement per reservation line.
	var order struct {
		Items []struct {
			ProductID model.ID `bson:"product_id"`
			Quantity  int      `bson:"quantity"`
		} `bson:"items"`
	}
	if err := server.database.Collection("orders").FindOne(t.Context(), bson.M{"_id": refundOrder}).Decode(&order); err != nil ||
		len(order.Items) != 1 {
		t.Fatalf("refund order: %+v, %v", order, err)
	}
	stock := func() int {
		t.Helper()
		var product struct {
			Stock int `bson:"stock"`
		}
		if err := server.database.Collection("products").FindOne(t.Context(),
			bson.M{"_id": order.Items[0].ProductID}).Decode(&product); err != nil {
			t.Fatalf("product: %v", err)
		}
		return product.Stock
	}
	before := stock()
	requireError(t, server.request(t, http.MethodPost, path("seller/returns/", refundReturn.ID, "restock"), outsider.Token, "", nil),
		http.StatusForbidden, "forbidden")
	restocked := sellerAct(refundReturn.ID, "restock", nil)
	requireSuccess(t, restocked, http.StatusOK)
	if got := decode(restocked); got.RestockedAt == nil || got.Status != model.ReturnStatusRefundRequested {
		t.Fatalf("restocked return = %+v", got)
	}
	if after := stock(); after != before+order.Items[0].Quantity {
		t.Fatalf("stock after restock = %d, want %d", after, before+order.Items[0].Quantity)
	}
	movements, err := server.database.Collection("inventory_movements").CountDocuments(t.Context(), bson.M{
		"product_id": order.Items[0].ProductID, "type": model.InventoryMovementRestocked, "delta": order.Items[0].Quantity,
	})
	if err != nil || movements != 1 {
		t.Fatalf("restocked movements = %d, %v", movements, err)
	}
	requireError(t, sellerAct(refundReturn.ID, "restock", nil), http.StatusConflict, "already_restocked")
	if after := stock(); after != before+order.Items[0].Quantity {
		t.Fatalf("a second restock changed stock: %d", after)
	}

	// Exchange path: reject first is final, so use a second order.
	exchange := decode(request(exchangeOrder, map[string]any{"kind": "exchange", "reason": "wrong_item"}))
	requireSuccess(t, sellerAct(exchange.ID, "approve", nil), http.StatusOK)
	requireSuccess(t, customerAct(exchange.ID, "shipped", map[string]any{"carrier": "Flash", "tracking": "FL-1"}),
		http.StatusOK)
	requireError(t, sellerAct(exchange.ID, "replacement", map[string]any{"carrier": "Flash", "tracking": "FL-2"}),
		http.StatusConflict, "return_state_changed")
	requireSuccess(t, sellerAct(exchange.ID, "received", nil), http.StatusOK)
	shipped := sellerAct(exchange.ID, "replacement", map[string]any{"carrier": "Flash", "tracking": "FL-2"})
	requireSuccess(t, shipped, http.StatusOK)
	if got := decode(shipped); got.Status != model.ReturnStatusReplacementShipped || got.ReplacementTracking != "FL-2" {
		t.Fatalf("replacement = %+v", got)
	}
	// An exchange never goes back into stock: the returned item replaced the one sent.
	requireError(t, sellerAct(exchange.ID, "restock", nil), http.StatusConflict, "restock_unavailable")

	// Lists: the customer's newest first; the shop's open queue is empty now.
	mine := server.request(t, http.MethodGet, "/api/v1/returns", customer.Token, "", nil)
	requireSuccess(t, mine, http.StatusOK)
	var listed []model.ReturnRequest
	decodeJSON(t, mine.Data, &listed)
	if len(listed) != 2 || listed[0].ID != exchange.ID {
		t.Fatalf("customer returns = %+v", listed)
	}
	open := server.request(t, http.MethodGet, "/api/v1/seller/returns?status=open", seller.Token, "", nil)
	requireSuccess(t, open, http.StatusOK)
	decodeJSON(t, open.Data, &listed)
	if len(listed) != 0 {
		t.Fatalf("open shop returns after both finished = %+v", listed)
	}

	// Admins see every shop's returns: none open now, both closed, and the
	// refund return keeps the refund request it opened.
	admin := login(t, server, testAdminEmail, testPassword)
	adminList := func(query string) ([]model.ReturnRequest, model.PageMeta) {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/admin/returns"+query, admin.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var body struct {
			Data []model.ReturnRequest `json:"data"`
			Meta model.PageMeta        `json:"meta"`
		}
		decodeJSON(t, response.body, &body)
		return body.Data, body.Meta
	}
	if items, meta := adminList(""); len(items) != 0 || meta.Total != 0 {
		t.Fatalf("admin open returns = %+v (%+v)", items, meta)
	}
	closed, closedMeta := adminList("?status=closed&limit=1")
	if len(closed) != 1 || closedMeta.Total != 2 || closed[0].ID != exchange.ID {
		t.Fatalf("admin closed returns, newest first = %+v (%+v)", closed, closedMeta)
	}
	all, _ := adminList("?status=all")
	if len(all) != 2 || all[1].ID != refundReturn.ID || all[1].RefundRequestID == nil || all[1].CustomerName == "" {
		t.Fatalf("admin all returns = %+v", all)
	}
	requireError(t, server.request(t, http.MethodGet, "/api/v1/admin/returns?status=requested", admin.Token, "", nil),
		http.StatusBadRequest, "bad_request")
	requireError(t, server.request(t, http.MethodGet, "/api/v1/admin/returns", seller.Token, "", nil),
		http.StatusForbidden, "forbidden")

	// Seller analytics: both one-unit orders came back (a refund for damage, an
	// exchange for the wrong item), so each product's rate is 100%.
	stats := server.request(t, http.MethodGet, "/api/v1/seller/analytics", seller.Token, "", nil)
	requireSuccess(t, stats, http.StatusOK)
	var analytics model.SellerAnalytics
	decodeJSON(t, stats.Data, &analytics)
	if analytics.UnitsReturned != 2 || len(analytics.ReturnProducts) != 2 {
		t.Fatalf("analytics returns = %d units, %+v", analytics.UnitsReturned, analytics.ReturnProducts)
	}
	reasons := map[string]bool{}
	for _, product := range analytics.ReturnProducts {
		if product.UnitsSold != 1 || product.UnitsReturned != 1 || product.ReturnRateBps != 10000 ||
			len(product.Reasons) != 1 || product.Name == "" {
			t.Fatalf("returned product = %+v", product)
		}
		reasons[product.Reasons[0].Reason] = true
	}
	if !reasons[model.ReturnReasonDamaged] || !reasons[model.ReturnReasonWrongItem] {
		t.Fatalf("return reasons = %v", reasons)
	}

	// Both sides were told at each step.
	notices, err := server.database.Collection("notifications").CountDocuments(t.Context(),
		bson.M{"user_id": customer.User.ID, "type": model.NotificationTypeReturn})
	if err != nil || notices != 5 {
		t.Fatalf("customer return notices = %d, %v; want 5", notices, err)
	}

	// Returns are the customer's personal data: they are in the export.
	exported := server.request(t, http.MethodGet, "/api/v1/users/me/export", customer.Token, "", nil)
	requireSuccess(t, exported, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, exported.Data, &export)
	if export.FormatVersion != model.DataExportFormatVersion || len(export.ReturnRequests) != 2 {
		t.Fatalf("export returns = %d (format %d)", len(export.ReturnRequests), export.FormatVersion)
	}

	// A declined return and one the customer cancelled were never sent back:
	// analytics still count only the two returned units and leave both out.
	declined := decode(request(deliveredOrder(t, server, seller, customer, "return-declined", 60),
		map[string]any{"kind": "refund", "reason": "changed_mind"}))
	requireSuccess(t, sellerAct(declined.ID, "reject", map[string]any{"note": "Opened and used, so it cannot come back"}),
		http.StatusOK)
	cancelled := decode(request(deliveredOrder(t, server, seller, customer, "return-cancelled", 70),
		map[string]any{"kind": "refund", "reason": "not_as_described"}))
	requireSuccess(t, customerAct(cancelled.ID, "cancel", nil), http.StatusOK)
	stats = server.request(t, http.MethodGet, "/api/v1/seller/analytics", seller.Token, "", nil)
	requireSuccess(t, stats, http.StatusOK)
	analytics = model.SellerAnalytics{}
	decodeJSON(t, stats.Data, &analytics)
	if analytics.UnitsReturned != 2 || len(analytics.ReturnProducts) != 2 {
		t.Fatalf("analytics after a declined and a cancelled return = %d units, %+v",
			analytics.UnitsReturned, analytics.ReturnProducts)
	}
	for _, product := range analytics.ReturnProducts {
		if strings.Contains(product.Name, "declined") || strings.Contains(product.Name, "cancelled") {
			t.Fatalf("a return that never came back is counted: %+v", product)
		}
	}

	// The admin sales report counts the same returns per shop: every order
	// here was paid today, so the default range holds them.
	sales := server.request(t, http.MethodGet, "/api/v1/admin/sales", admin.Token, "", nil)
	requireSuccess(t, sales, http.StatusOK)
	var report model.AdminSalesReport
	decodeJSON(t, sales.Data, &report)
	if report.Totals.UnitsReturned != 2 || len(report.ShopReturns) != 1 {
		t.Fatalf("sales returns = %d units, %+v", report.Totals.UnitsReturned, report.ShopReturns)
	}
	shop := report.ShopReturns[0]
	if shop.UnitsReturned != 2 || shop.UnitsSold != 4 || shop.ReturnRateBps != 5000 || shop.SellerName == "" {
		t.Fatalf("shop returns = %+v, want 2 of the 4 units bought (50%%)", shop)
	}
}
