//go:build integration

package app_test

import (
	"encoding/json"
	"net/http"
	"slices"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"ecommerce/backend/internal/platform/config"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestDemoCatalogSeedBuildsTheStoreOnce(t *testing.T) {
	seedCatalog := func(cfg *config.Config) { cfg.SeedDemoCatalog = true }
	server := newIntegrationServerWithConfig(t, seedCatalog)
	customer := login(t, server, testCustomerEmail, testPassword)

	products := demoCatalogProducts(t, server)
	if len(products.Items) != 10 || products.Meta.Total != 10 {
		t.Fatalf("seeded %d products (total %d), want 10", len(products.Items), products.Meta.Total)
	}
	byName := map[string]model.Product{}
	for _, product := range products.Items {
		if len(product.Images) != 1 {
			t.Fatalf("%s has %d images, want 1 uploaded photo", product.Name, len(product.Images))
		}
		byName[product.Name] = product
	}
	if byName["Vitamin C Brightening Serum"].Stock != 0 || len(byName["Cotton Oversized T-Shirt"].Variants) != 3 {
		t.Fatalf("missing sold-out or variant product: %+v", byName)
	}

	orders := demoCatalogOrders(t, server, customer.Token)
	statuses := make([]string, 0, len(orders))
	for _, order := range orders {
		statuses = append(statuses, order.Status)
		if order.ShippingAddress == nil {
			t.Fatalf("order %s has no shipping address snapshot", order.ID.Hex())
		}
		switch order.Status {
		case model.OrderStatusDelivered:
			if !hasCoupon(order, "WELCOME50") || order.TrackingNumber == "" {
				t.Fatalf("delivered order lacks its coupon or tracking: %+v", order)
			}
		case model.OrderStatusShipped:
			if !hasCoupon(order, "SHOP10") || order.TrackingNumber == "" {
				t.Fatalf("shipped order lacks its coupon or tracking: %+v", order)
			}
		}
	}
	slices.Sort(statuses)
	want := []string{
		model.OrderStatusDelivered, model.OrderStatusPaid,
		model.OrderStatusPendingPayment, model.OrderStatusShipped,
	}
	slices.Sort(want)
	if !slices.Equal(statuses, want) {
		t.Fatalf("seeded order statuses %v, want %v", statuses, want)
	}

	cartResponse := server.request(t, http.MethodGet, "/api/v1/cart", customer.Token, "", nil)
	requireSuccess(t, cartResponse, http.StatusOK)
	var cart model.Cart
	decodeJSON(t, cartResponse.Data, &cart)
	if len(cart.Items) != 2 {
		t.Fatalf("seeded cart has %d lines, want 2", len(cart.Items))
	}
	reviewsResponse := server.request(t, http.MethodGet,
		"/api/v1/products/"+byName["Wireless Noise-Cancelling Headphones"].ID.Hex()+"/reviews", "", "", nil)
	requireSuccess(t, reviewsResponse, http.StatusOK)
	var reviews model.ReviewPage
	decodeJSON(t, reviewsResponse.Data, &reviews)
	if len(reviews.Items) != 1 || len(reviews.Items[0].Photos) != 1 {
		t.Fatalf("headphones want 1 review with 1 photo, got %+v", reviews.Items)
	}
	for _, path := range []string{"/api/v1/refund-requests", "/api/v1/support/tickets", "/api/v1/wishlist"} {
		response := server.request(t, http.MethodGet, path, customer.Token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		var items []json.RawMessage
		decodeJSON(t, response.Data, &items)
		if len(items) == 0 {
			t.Fatalf("%s is empty after seeding", path)
		}
	}

	seller := login(t, server, testSellerEmail, testPassword)
	if demand := restockDemand(t, server, seller.Token); len(demand) != 1 ||
		demand[0].ProductID != byName["Vitamin C Brightening Serum"].ID || demand[0].Waiting != 1 {
		t.Fatalf("seeded restock demand = %+v", demand)
	}

	// One chat: read by the shop up to its reply, the customer's thanks unread.
	shopChats := server.request(t, http.MethodGet, "/api/v1/seller/conversations", seller.Token, "", nil)
	requireSuccess(t, shopChats, http.StatusOK)
	var chats []model.Conversation
	decodeJSON(t, shopChats.Data, &chats)
	if len(chats) != 1 || chats[0].SellerUnread != 1 || chats[0].CustomerUnread != 1 ||
		chats[0].LastSenderSide != model.ChatSideCustomer {
		t.Fatalf("seeded chats = %+v", chats)
	}

	questionsResponse := server.request(t, http.MethodGet,
		"/api/v1/products/"+byName["Wireless Noise-Cancelling Headphones"].ID.Hex()+"/questions", "", "", nil)
	requireSuccess(t, questionsResponse, http.StatusOK)
	var questions []model.ProductQuestion
	decodeJSON(t, questionsResponse.Data, &questions)
	answeredQuestions := 0
	for _, question := range questions {
		if question.Answer != "" {
			answeredQuestions++
		}
	}
	if len(questions) != 2 || answeredQuestions != 1 {
		t.Fatalf("seeded questions = %+v", questions)
	}

	// The seller reported a review and a question, so the admin queue has work.
	admin := login(t, server, testAdminEmail, testPassword)
	reportsResponse := server.request(t, http.MethodGet, "/api/v1/admin/reports", admin.Token, "", nil)
	requireSuccess(t, reportsResponse, http.StatusOK)
	var reported []model.ReportedContent
	decodeJSON(t, reportsResponse.Data, &reported)
	if len(reported) != 2 || reported[0].ContentMissing || reported[1].ContentMissing {
		t.Fatalf("seeded report queue = %+v", reported)
	}

	// Two flash sales run, and the cart prices the sneakers at the sale.
	salesResponse := server.request(t, http.MethodGet, "/api/v1/flash-sales", "", "", nil)
	requireSuccess(t, salesResponse, http.StatusOK)
	var onSale []model.Product
	decodeJSON(t, salesResponse.Data, &onSale)
	if len(onSale) != 2 || onSale[0].FlashSale == nil {
		t.Fatalf("seeded flash sales = %+v", onSale)
	}
	saleLines := 0
	for _, item := range cart.Items {
		if !item.FlashSaleID.IsZero() && item.PriceSatang < item.RegularPriceSatang {
			saleLines++
		}
	}
	if saleLines != 1 {
		t.Fatalf("cart should price the sneakers at the sale: %+v", cart.Items)
	}

	// A restart finds the catalog and leaves it as it is.
	restartApplication(t, server, seedCatalog)
	if again := demoCatalogProducts(t, server); again.Meta.Total != 10 {
		t.Fatalf("restart changed the catalog to %d products", again.Meta.Total)
	}
	if again := demoCatalogOrders(t, server, customer.Token); len(again) != len(orders) {
		t.Fatalf("restart changed the orders from %d to %d", len(orders), len(again))
	}
}

func TestDemoUsersSeededBeforeConsentsGetThemOnRestart(t *testing.T) {
	server := newIntegrationServer(t)
	users := server.database.Collection("users")
	if _, err := users.UpdateOne(t.Context(),
		bson.M{"email": testCustomerEmail}, bson.M{"$unset": bson.M{"consents": ""}},
	); err != nil {
		t.Fatalf("remove seeded consents: %v", err)
	}
	customer := login(t, server, testCustomerEmail, testPassword)
	if consentState(t, server, customer.Token).PrivacyPolicyAccepted {
		t.Fatal("the legacy demo user should start without an accepted policy")
	}

	restartApplication(t, server, nil)

	state := consentState(t, server, customer.Token)
	if !state.PrivacyPolicyAccepted || state.Marketing {
		t.Fatalf("restart consents = %+v, want the current policy accepted and marketing off", state)
	}
}

func demoCatalogProducts(t *testing.T, server *integrationServer) model.ProductPage {
	t.Helper()
	response := server.request(t, http.MethodGet, "/api/v1/products?limit=50", "", "", nil)
	requireSuccess(t, response, http.StatusOK)
	var page model.ProductPage
	decodeJSON(t, response.Data, &page)
	return page
}

func demoCatalogOrders(t *testing.T, server *integrationServer, token string) []model.Order {
	t.Helper()
	response := server.request(t, http.MethodGet, "/api/v1/orders", token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var orders []model.Order
	decodeJSON(t, response.Data, &orders)
	return orders
}

func consentState(t *testing.T, server *integrationServer, token string) model.ConsentState {
	t.Helper()
	response := server.request(t, http.MethodGet, "/api/v1/users/me/consents", token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var state model.ConsentState
	decodeJSON(t, response.Data, &state)
	return state
}

func hasCoupon(order model.Order, code string) bool {
	return slices.ContainsFunc(order.CouponApplications, func(applied model.OrderCouponApplication) bool {
		return applied.Code == code
	})
}
