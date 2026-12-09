//go:build integration

package app_test

import (
	"net/http"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
)

func TestWishlistPriceDropsAndFlashSalesNotifyWishlisters(t *testing.T) {
	server := newIntegrationServerWithConfig(t, fastPushLogConfig)
	seller := login(t, server, testSellerEmail, testPassword)
	firstUser := registerCustomer(t, server, "deal.first@example.com")
	first := login(t, server, firstUser.Email, testPassword)
	secondUser := registerCustomer(t, server, "deal.second@example.com")
	second := login(t, server, secondUser.Email, testPassword)
	bystander := login(t, server, testCustomerEmail, testPassword)

	// An app released before wishlist_deals sends four fields: the new one
	// keeps its default. Then second turns it off.
	prefs := func(token string, body map[string]any) model.NotificationPreferences {
		response := server.request(t, http.MethodPut, "/api/v1/users/me/notification-preferences", token, "", body)
		requireSuccess(t, response, http.StatusOK)
		var saved model.NotificationPreferences
		decodeJSON(t, response.Data, &saved)
		return saved
	}
	legacy := map[string]any{"orders": true, "stock_alerts": true, "questions": true, "shops": true}
	if saved := prefs(second.Token, legacy); !saved.WishlistDeals {
		t.Fatalf("a four-field save must keep wishlist_deals on, got %+v", saved)
	}
	off := map[string]any{"orders": true, "stock_alerts": true, "questions": true, "shops": true, "wishlist_deals": false}
	if saved := prefs(second.Token, off); saved.WishlistDeals {
		t.Fatalf("wishlist_deals should be off, got %+v", saved)
	}
	if saved := prefs(second.Token, legacy); saved.WishlistDeals {
		t.Fatalf("a four-field save must not turn wishlist_deals back on, got %+v", saved)
	}
	for i, session := range []sessionData{first, second} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/users/me/push-tokens", session.Token, "", map[string]any{
			"token": "fcm:deal-device:" + string(rune('a'+i)), "platform": "android",
		}), http.StatusOK)
	}

	lamp := createProduct(t, server, seller.Token, validProduct("Deal lamp", 1000))
	for _, session := range []sessionData{first, second} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/wishlist/"+lamp.ID.Hex(), session.Token, "", nil), http.StatusOK)
	}
	stop := runWorkers(t, server)
	defer stop()

	setPrice := func(product model.Product, price float64) {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/products/"+product.ID.Hex(), seller.Token, "",
			validProduct(product.Name, price)), http.StatusOK)
	}
	setPrice(lamp, 900) // 10% off
	drop := waitForNotification(t, server, first.Token, model.NotificationTypePriceDrop)
	if drop.Data["product_id"] != lamp.ID.Hex() || drop.Body != "Deal lamp is now ฿900.00 (was ฿1,000.00)." {
		t.Fatalf("price drop = %+v", drop)
	}
	waitForNotification(t, server, second.Token, model.NotificationTypePriceDrop)
	waitForPushState(t, server, firstUser.ID, model.NotificationTypePriceDrop, model.PushStateSent)
	waitForPushState(t, server, secondUser.ID, model.NotificationTypePriceDrop, model.PushStateSkipped)

	setPrice(lamp, 800) // another cut the same day: no second alert
	setPrice(lamp, 790) // about 1%: no event at all
	waitForOutboxDrained(t, server)
	events, err := server.database.Collection("notification_outbox").CountDocuments(t.Context(),
		bson.M{"type": model.NotificationTypePriceDrop, "data.product_id": lamp.ID.Hex()})
	if err != nil || events != 2 {
		t.Fatalf("price drop events = %d, %v; want 2 (the 1%% cut adds none)", events, err)
	}
	for _, session := range []sessionData{first, second} {
		if got := countNotifications(t, server, session.Token, model.NotificationTypePriceDrop); got != 1 {
			t.Fatalf("price drop alerts = %d, want 1 per day", got)
		}
	}
	if got := countNotifications(t, server, bystander.Token, model.NotificationTypePriceDrop); got != 0 {
		t.Fatalf("a customer without the wishlist entry got %d alerts", got)
	}

	// Flash sales notify at their start; a cancelled one never does.
	kettle := createProduct(t, server, seller.Token, validProduct("Deal kettle", 1500))
	mug := createProduct(t, server, seller.Token, validProduct("Deal mug", 300))
	for _, product := range []model.Product{kettle, mug} {
		requireSuccess(t, server.request(t, http.MethodPut, "/api/v1/wishlist/"+product.ID.Hex(), first.Token, "", nil), http.StatusOK)
	}
	sale := func(product model.Product, start time.Time) model.FlashSaleView {
		response := server.request(t, http.MethodPost, "/api/v1/seller/flash-sales", seller.Token, "", map[string]any{
			"product_id": product.ID.Hex(), "discount_percent": 20, "quantity_limit": 5, "per_customer_limit": 1,
			"starts_at": start, "ends_at": start.Add(2 * time.Hour),
		})
		requireSuccess(t, response, http.StatusCreated)
		var view model.FlashSaleView
		decodeJSON(t, response.Data, &view)
		return view
	}
	start := time.Now().UTC().Add(3 * time.Second)
	sale(kettle, start)
	cancelled := sale(mug, start)
	requireSuccess(t, server.request(t, http.MethodPost, "/api/v1/seller/flash-sales/"+cancelled.ID.Hex()+"/cancel",
		seller.Token, "", nil), http.StatusOK)
	if got := countNotifications(t, server, first.Token, model.NotificationTypeWishlistFlashSale); got != 0 {
		t.Fatalf("flash sale alert sent before its start: %d", got)
	}
	time.Sleep(time.Until(start))
	flash := waitForNotification(t, server, first.Token, model.NotificationTypeWishlistFlashSale)
	if flash.Data["product_id"] != kettle.ID.Hex() || flash.Body != "Deal kettle is 20% off for a limited time." {
		t.Fatalf("flash sale alert = %+v", flash)
	}
	waitForOutboxDrained(t, server)
	if got := countNotifications(t, server, first.Token, model.NotificationTypeWishlistFlashSale); got != 1 {
		t.Fatalf("flash sale alerts = %d; the cancelled sale must send none", got)
	}

	export := server.request(t, http.MethodGet, "/api/v1/users/me/export", second.Token, "", nil)
	requireSuccess(t, export, http.StatusOK)
	var exported model.PersonalDataExport
	decodeJSON(t, export.Data, &exported)
	if exported.FormatVersion != model.DataExportFormatVersion || exported.PushPreferences.WishlistDeals || !exported.PushPreferences.Orders {
		t.Fatalf("export = format %d, prefs %+v", exported.FormatVersion, exported.PushPreferences)
	}
}

// waitForOutboxDrained waits until no notification event is due or being
// delivered (events scheduled for later do not count).
func waitForOutboxDrained(t *testing.T, server *integrationServer) {
	t.Helper()
	deadline := time.Now().Add(10 * time.Second)
	for {
		open, err := server.database.Collection("notification_outbox").CountDocuments(t.Context(), bson.M{
			"status":       bson.M{"$in": bson.A{model.NotificationOutboxPending, model.NotificationOutboxProcessing}},
			"available_at": bson.M{"$lte": time.Now().UTC()},
		})
		if err == nil && open == 0 {
			return
		}
		if time.Now().After(deadline) {
			t.Fatalf("notification outbox still has %d open events (err=%v)", open, err)
		}
		time.Sleep(100 * time.Millisecond)
	}
}
