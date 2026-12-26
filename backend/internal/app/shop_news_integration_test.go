//go:build integration

package app_test

import (
	"net/http"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestShopNewsFromSendingToRemoval(t *testing.T) {
	server := newIntegrationServer(t)
	defer runWorkers(t, server)()
	seller := login(t, server, testSellerEmail, testPassword)
	admin := login(t, server, testAdminEmail, testPassword)
	follower := login(t, server, testCustomerEmail, testPassword)
	registerCustomer(t, server, "quiet.follower@example.com")
	quiet := login(t, server, "quiet.follower@example.com", testPassword)
	product := createProduct(t, server, seller.Token, validProduct("News lamp", 300))
	shop := "/api/v1/sellers/" + product.SellerID.Hex()

	requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", quiet.Token, "",
		map[string]any{"orders": true, "stock_alerts": true, "questions": true, "shops": true, "shop_news": false}), http.StatusOK)
	for _, token := range []string{follower.Token, quiet.Token} {
		requireSuccess(t, server.request(t, http.MethodPut, shop+"/follow", token, "", nil), http.StatusOK)
	}

	send := func(token, text, productID string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/seller/news", token, "",
			map[string]any{"text": text, "product_id": productID})
	}
	requireError(t, send(seller.Token, " Hi ", ""), http.StatusBadRequest, "invalid_shop_news")
	requireError(t, send(seller.Token, strings.Repeat("ก", 301), ""), http.StatusBadRequest, "invalid_shop_news")
	requireError(t, send(follower.Token, "We moved house", ""), http.StatusForbidden, "forbidden")
	if response := send(seller.Token, "Look at this one", model.NewID().Hex()); response.status == http.StatusCreated {
		t.Fatal("news about a product that is not the shop's was sent")
	}

	sent := send(seller.Token, "New lamps\n arrive on Friday", product.ID.Hex())
	requireSuccess(t, sent, http.StatusCreated)
	var news model.ShopNews
	decodeJSON(t, sent.Data, &news)
	got := waitForNotification(t, server, follower.Token, model.NotificationTypeShopNews)
	if got.Body != "New lamps arrive on Friday" || got.Data["news_id"] != news.ID.Hex() || got.Data["product_id"] != product.ID.Hex() {
		t.Fatalf("notification = %+v", got)
	}
	inbox := func(token string) string {
		t.Helper()
		response := server.request(t, http.MethodGet, "/api/v1/notifications?limit=50", token, "", nil)
		requireSuccess(t, response, http.StatusOK)
		return string(response.Data)
	}
	if strings.Contains(inbox(quiet.Token), news.ID.Hex()) {
		t.Fatal("a follower who switched shop news off got it")
	}

	// Customers report it, never the shop itself; an admin removes it.
	report := func(token string) apiResponse {
		return server.request(t, http.MethodPost, "/api/v1/reports", token, "",
			map[string]any{"target_type": "shop_news", "target_id": news.ID.Hex(), "reason": "spam"})
	}
	requireSuccess(t, report(follower.Token), http.StatusCreated)
	requireError(t, report(seller.Token), http.StatusForbidden, "own_content")
	response := server.request(t, http.MethodGet, "/api/v1/admin/reports?type=shop_news", admin.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	if !strings.Contains(string(response.Data), "New lamps arrive on Friday") {
		t.Fatalf("queue = %s", response.Data)
	}
	remove := "/api/v1/admin/shop-news/" + news.ID.Hex() + "?reason=spam"
	requireError(t, server.request(t, http.MethodDelete, remove, seller.Token, "", nil), http.StatusForbidden, "forbidden")
	requireSuccess(t, server.request(t, http.MethodDelete, remove, admin.Token, "", nil), http.StatusOK)
	requireError(t, server.request(t, http.MethodDelete, remove, admin.Token, "", nil), http.StatusNotFound, "not_found")
	if strings.Contains(inbox(follower.Token), news.ID.Hex()) {
		t.Fatal("removed news is still in the inbox")
	}
	if told := waitForNotification(t, server, seller.Token, model.NotificationTypeContentRemoved); told.Data["removed"] != "shop_news" {
		t.Fatalf("the shop was told %+v", told)
	}
	response = server.request(t, http.MethodGet, shop+"/news", "", "", nil)
	requireSuccess(t, response, http.StatusOK)
	if string(response.Data) != "[]" {
		t.Fatalf("shop page = %s", response.Data)
	}

	// Removed news still counts towards the week's two.
	second := send(seller.Token, "Second message of the week", "")
	requireSuccess(t, second, http.StatusCreated)
	requireError(t, send(seller.Token, "Third message of the week", ""), http.StatusConflict, "shop_news_limit")
	decodeJSON(t, second.Data, &news)
	own := "/api/v1/seller/news/" + news.ID.Hex()
	requireSuccess(t, server.request(t, http.MethodDelete, own, seller.Token, "", nil), http.StatusOK)
	response = server.request(t, http.MethodGet, "/api/v1/seller/news", seller.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var mine model.ShopNewsOverview
	decodeJSON(t, response.Data, &mine)
	if mine.LeftThisWeek != 0 || len(mine.Items) != 0 {
		t.Fatalf("overview = %+v", mine)
	}
	response = server.request(t, http.MethodGet, "/api/v1/users/me/export", seller.Token, "", nil)
	requireSuccess(t, response, http.StatusOK)
	var export model.PersonalDataExport
	decodeJSON(t, response.Data, &export)
	if len(export.ShopNews) != 2 {
		t.Fatalf("export holds %d messages", len(export.ShopNews))
	}
}
