//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestFlashSaleFromScheduleToSoldOut(t *testing.T) {
	server := newIntegrationServer(t)
	seller := login(t, server, testSellerEmail, testPassword)
	customer := login(t, server, testCustomerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	product := createProduct(t, server, seller.Token, validProduct("Flash Kettle", 1000))

	now := time.Now().UTC()
	saleBody := func(start time.Time, percent, units, perCustomer int) map[string]any {
		return map[string]any{
			"product_id": product.ID.Hex(), "discount_percent": percent,
			"quantity_limit": units, "per_customer_limit": perCustomer,
			"starts_at": start, "ends_at": start.Add(2 * time.Hour),
		}
	}
	requireError(t, server.request(t, http.MethodPost, "/api/v1/seller/flash-sales", seller.Token, "",
		saleBody(now, 95, 3, 2)), http.StatusBadRequest, "invalid_flash_sale")
	requireError(t, server.request(t, http.MethodPost, "/api/v1/seller/flash-sales", customer.Token, "",
		saleBody(now, 20, 3, 2)), http.StatusForbidden, "forbidden")

	created := server.request(t, http.MethodPost, "/api/v1/seller/flash-sales", seller.Token, "", saleBody(now, 20, 3, 2))
	requireSuccess(t, created, http.StatusCreated)
	var sale model.FlashSaleView
	decodeJSON(t, created.Data, &sale)
	if sale.Status != model.FlashSaleStatusActive || sale.RemainingUnits != 3 {
		t.Fatalf("new sale = %+v", sale)
	}
	requireError(t, server.request(t, http.MethodPost, "/api/v1/seller/flash-sales", seller.Token, "",
		saleBody(now.Add(time.Hour), 10, 5, 1)), http.StatusConflict, "flash_sale_overlap")

	// Shoppers see the sale price on the product and in the sale listing.
	loadProduct := func() model.Product {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/products/"+product.ID.Hex(), "", "", nil)
		requireSuccess(t, response, http.StatusOK)
		var loaded model.Product
		decodeJSON(t, response.Data, &loaded)
		return loaded
	}
	if offer := loadProduct().FlashSale; offer == nil || offer.SalePriceSatang != 80000 || offer.PerCustomerLimit != 2 {
		t.Fatalf("product flash sale = %+v", offer)
	}
	listing := server.request(t, http.MethodGet, "/api/v1/flash-sales", "", "", nil)
	requireSuccess(t, listing, http.StatusOK)
	var onSale []model.Product
	decodeJSON(t, listing.Data, &onSale)
	if len(onSale) != 1 || onSale[0].ID != product.ID {
		t.Fatalf("flash sale listing = %+v", onSale)
	}

	checkout := func(key string, quantity int) apiResponse {
		t.Helper()
		requireSuccess(t, server.request(t, http.MethodDelete, "/api/v1/cart/clear", customer.Token, "", nil), http.StatusOK)
		requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", customer.Token, "", map[string]any{
			"product_id": product.ID.Hex(), "quantity": quantity,
		}), http.StatusOK)
		return server.request(t, http.MethodPost, "/api/v1/cart/checkout", customer.Token, key, map[string]any{})
	}
	// More than the per-customer limit is refused.
	requireError(t, checkout("integration-flash-0001", 3), http.StatusConflict, "flash_sale_limit")

	first := checkout("integration-flash-0002", 2)
	requireSuccess(t, first, http.StatusOK)
	var firstCheckout checkoutData
	decodeJSON(t, first.Data, &firstCheckout)
	order := loadCustomerOrder(t, server, customer.Token, firstCheckout.OrderIDs[0])
	line := order.Items[0]
	if line.PriceSatang != 80000 || line.RegularPriceSatang != 100000 || line.FlashSaleID != sale.ID ||
		order.SubtotalSatang != 160000 {
		t.Fatalf("sale-priced order line = %+v (subtotal %d)", line, order.SubtotalSatang)
	}
	// The customer's allowance is used up while the checkout is pending.
	requireError(t, checkout("integration-flash-0003", 1), http.StatusConflict, "flash_sale_limit")

	// Cancelling returns the units to the sale and to the allowance.
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/orders/"+firstCheckout.OrderIDs[0]+"/cancel",
		customer.Token, "", nil), http.StatusOK)
	if offer := loadProduct().FlashSale; offer == nil || offer.RemainingUnits != 3 {
		t.Fatalf("units not released: %+v", offer)
	}

	paid := checkout("integration-flash-0004", 2)
	requireSuccess(t, paid, http.StatusOK)
	var paidCheckout checkoutData
	decodeJSON(t, paid.Data, &paidCheckout)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/payments/mock/confirm", customer.Token, "", map[string]any{
		"reference": paidCheckout.Payment.Reference,
	}), http.StatusOK)

	// Another customer takes the last unit; the product then sells at its
	// regular price again.
	registerCustomer(t, server, "flash-other@example.com")
	other := login(t, server, "flash-other@example.com", testPassword)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/add", other.Token, "", map[string]any{
		"product_id": product.ID.Hex(), "quantity": 2,
	}), http.StatusOK)
	requireError(t, server.request(t, http.MethodPost, "/api/v1/cart/checkout", other.Token,
		"integration-flash-other-0001", map[string]any{}), http.StatusConflict, "flash_sale_limit")
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/cart/buy-now", other.Token,
		"integration-flash-other-0002", map[string]any{"product_id": product.ID.Hex(), "quantity": 1}), http.StatusOK)
	if offer := loadProduct().FlashSale; offer != nil {
		t.Fatalf("a sold-out sale should leave the regular price: %+v", offer)
	}

	sellerSales := server.request(t, http.MethodGet, "/api/v1/seller/flash-sales", seller.Token, "", nil)
	requireSuccess(t, sellerSales, http.StatusOK)
	var views []model.FlashSaleView
	decodeJSON(t, sellerSales.Data, &views)
	if len(views) != 1 || views[0].Status != model.FlashSaleStatusSoldOut || views[0].RemainingUnits != 0 {
		t.Fatalf("seller sales = %+v", views)
	}

	// A scheduled sale on another product: the admin cancels it, audited.
	later := createProduct(t, server, seller.Token, validProduct("Flash Toaster", 500))
	scheduled := server.request(t, http.MethodPost, "/api/v1/seller/flash-sales", seller.Token, "", map[string]any{
		"product_id": later.ID.Hex(), "discount_percent": 10, "quantity_limit": 5, "per_customer_limit": 1,
		"starts_at": now.Add(24 * time.Hour), "ends_at": now.Add(26 * time.Hour),
	})
	requireSuccess(t, scheduled, http.StatusCreated)
	var upcoming model.FlashSaleView
	decodeJSON(t, scheduled.Data, &upcoming)
	adminList := server.request(t, http.MethodGet, "/api/v1/admin/flash-sales?status=scheduled", admin.Token, "", nil)
	requireSuccess(t, adminList, http.StatusOK)
	decodeJSON(t, adminList.Data, &views)
	if len(views) != 1 || views[0].ID != upcoming.ID {
		t.Fatalf("admin scheduled sales = %+v", views)
	}
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/admin/flash-sales/"+upcoming.ID.Hex()+"/cancel",
		admin.Token, "", nil), http.StatusOK)
	requireError(t, server.request(t, http.MethodPost, "/api/v1/seller/flash-sales/"+upcoming.ID.Hex()+"/cancel",
		seller.Token, "", nil), http.StatusConflict, "flash_sale_closed")
	audit := server.request(t, http.MethodGet, "/api/v1/admin/audit-logs", admin.Token, "", nil)
	requireSuccess(t, audit, http.StatusOK)
	var logs struct {
		Items []model.AdminAuditLog `json:"items"`
	}
	decodeJSON(t, audit.Data, &logs)
	found := false
	for _, entry := range logs.Items {
		found = found || (entry.Action == "flash_sale.cancelled" && entry.TargetID == upcoming.ID)
	}
	if !found {
		t.Fatal("admin cancellation should be audited")
	}
}

func loadCustomerOrder(t *testing.T, server *integrationServer, token, orderID string) model.Order {
	t.Helper()
	response := server.request(t, http.MethodGet, "/api/v1/orders/"+orderID, token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var order model.Order
	decodeJSON(t, response.Data, &order)
	return order
}
