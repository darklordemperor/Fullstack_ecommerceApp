package usecase

import (
	"context"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestIsPriceDropNeedsFivePercent(t *testing.T) {
	for _, test := range []struct {
		before, after int64
		want          bool
	}{
		{100000, 95000, true},  // exactly 5%
		{100000, 95001, false}, // just under 5%
		{100000, 50000, true},
		{100000, 100000, false},
		{100000, 120000, false},
		{0, 0, false},
		{100000, 0, false},
	} {
		if got := model.IsPriceDrop(test.before, test.after); got != test.want {
			t.Errorf("IsPriceDrop(%d, %d) = %v, want %v", test.before, test.after, got, test.want)
		}
	}
	if got := model.FormatBaht(123456789); got != "฿1,234,567.89" {
		t.Fatalf("FormatBaht = %q", got)
	}
}

// updatableProducts accepts updates so ProductUsecase.Update succeeds.
type updatableProducts struct{ *checkoutProductRepo }

func (updatableProducts) Update(context.Context, model.ID, model.ID, model.Product) (bool, error) {
	return true, nil
}

func TestProductPriceCutEnqueuesWishlistAlert(t *testing.T) {
	sellerID := model.NewID()
	productID := model.NewID()
	request := func(price float64) model.ProductRequest {
		return model.ProductRequest{Name: "Desk lamp", Description: "Warm light", Price: price, Stock: 3, Category: "Home"}
	}
	for _, test := range []struct {
		name     string
		newPrice float64
		alerts   int
	}{
		{"ten percent off", 900, 1},
		{"five percent off", 950, 1},
		{"two percent off", 980, 0},
		{"price rise", 1200, 0},
		{"same price", 1000, 0},
	} {
		t.Run(test.name, func(t *testing.T) {
			outbox := &notificationOutboxFake{}
			products := updatableProducts{&checkoutProductRepo{products: map[model.ID]*model.Product{
				productID: {ID: productID, SellerID: sellerID, Name: "Desk lamp", Price: 1000, PriceSatang: 100000},
			}}}
			uc := NewProductUsecase(products, &checkoutUserRepo{}).WithFollowerFanout(outbox, checkoutTx{})
			if _, err := uc.Update(context.Background(), productID, sellerID, request(test.newPrice)); err != nil {
				t.Fatalf("update: %v", err)
			}
			if len(outbox.events) != test.alerts {
				t.Fatalf("events = %d, want %d", len(outbox.events), test.alerts)
			}
			if test.alerts == 0 {
				return
			}
			event := outbox.events[0]
			if event.Type != model.NotificationTypePriceDrop || event.SellerID != sellerID ||
				event.Data["product_id"] != productID.Hex() || event.Data["drop_date"] != time.Now().UTC().Format(time.DateOnly) ||
				!strings.Contains(event.Body, "(was ฿1,000.00)") {
				t.Fatalf("unexpected event %+v", event)
			}
		})
	}
}

func TestFlashSaleEnqueuesWishlistAlertAtItsStart(t *testing.T) {
	now := time.Date(2026, 12, 6, 12, 0, 0, 0, time.UTC)
	seller := model.NewID()
	product := &model.Product{ID: model.NewID(), SellerID: seller, Name: "Kettle", PriceSatang: 100000}
	outbox := &notificationOutboxFake{}
	repo := &flashSaleRepoStub{}
	uc := NewFlashSaleUsecase(repo, flashSaleProductsStub{product: product}).WithWishlistAlerts(outbox, checkoutTx{})
	uc.now = func() time.Time { return now }
	starts := now.Add(2 * time.Hour)
	if _, err := uc.Create(context.Background(), seller, model.FlashSaleRequest{
		ProductID: product.ID.Hex(), DiscountPercent: 20, QuantityLimit: 5, PerCustomerLimit: 1,
		StartsAt: starts, EndsAt: starts.Add(time.Hour),
	}); err != nil {
		t.Fatalf("create sale: %v", err)
	}
	if len(outbox.events) != 1 {
		t.Fatalf("events = %d", len(outbox.events))
	}
	event := outbox.events[0]
	if event.Type != model.NotificationTypeWishlistFlashSale || !event.AvailableAt.Equal(starts) ||
		event.EventKey != "flash_sale:"+repo.created[0].ID.Hex() || event.Data["flash_sale_id"] != repo.created[0].ID.Hex() {
		t.Fatalf("unexpected event %+v", event)
	}
}

type wishlistersFake map[model.ID][]model.ID

func (f wishlistersFake) ListWishlisterIDs(_ context.Context, productID, afterID model.ID, limit int) ([]model.ID, error) {
	var ids []model.ID
	for _, id := range f[productID] {
		if afterID.IsZero() || id.Hex() > afterID.Hex() {
			ids = append(ids, id)
		}
		if len(ids) == limit {
			break
		}
	}
	return ids, nil
}

type flashSaleFinderFake map[model.ID]*model.FlashSale

func (f flashSaleFinderFake) FindByID(_ context.Context, id model.ID) (*model.FlashSale, error) {
	return f[id], nil
}

func TestWishlistDealsGoToWishlistersOnlyWhileStillTrue(t *testing.T) {
	sellerID, productID := model.NewID(), model.NewID()
	first, second := model.NewID(), model.NewID()
	follower := model.NewID()
	now := time.Now().UTC()
	running := &model.FlashSale{ID: model.NewID(), ProductID: productID, StartsAt: now.Add(-time.Minute), EndsAt: now.Add(time.Hour), RemainingUnits: 4}
	cancelled := &model.FlashSale{ID: model.NewID(), ProductID: productID, StartsAt: now.Add(-time.Minute), EndsAt: now.Add(time.Hour), RemainingUnits: 4, CancelledAt: &now}
	soldOut := &model.FlashSale{ID: model.NewID(), ProductID: productID, StartsAt: now.Add(-time.Minute), EndsAt: now.Add(time.Hour)}
	priceDrop := func(price string) *model.NotificationOutboxEvent {
		return &model.NotificationOutboxEvent{
			EventKey: "price_drop:" + productID.Hex() + ":1", SellerID: sellerID, Type: model.NotificationTypePriceDrop,
			Data: map[string]string{"product_id": productID.Hex(), "price_satang": price, "drop_date": "2026-12-09"},
		}
	}
	saleEvent := func(sale *model.FlashSale) *model.NotificationOutboxEvent {
		return &model.NotificationOutboxEvent{
			EventKey: "flash_sale:" + sale.ID.Hex(), SellerID: sellerID, Type: model.NotificationTypeWishlistFlashSale,
			Data: map[string]string{"product_id": productID.Hex(), "flash_sale_id": sale.ID.Hex()},
		}
	}
	for _, test := range []struct {
		name   string
		event  *model.NotificationOutboxEvent
		hidden bool
		sent   int
	}{
		{"price still down", priceDrop("90000"), false, 2},
		{"price went back up", priceDrop("80000"), false, 0},
		{"sale running", saleEvent(running), false, 2},
		{"sale cancelled", saleEvent(cancelled), false, 0},
		{"sale sold out", saleEvent(soldOut), false, 0},
		{"price down on a hidden product", priceDrop("90000"), true, 0},
		{"sale of a hidden product", saleEvent(running), true, 0},
	} {
		t.Run(test.name, func(t *testing.T) {
			profiles := newSellerProfileFake(sellerID)
			profiles.follows["f"] = model.SellerFollow{UserID: follower, SellerID: sellerID, NotificationsEnabled: true}
			notifications := &notificationFake{}
			worker := NewNotificationFanoutWorker(nil, notifications, profiles,
				&checkoutProductRepo{products: map[model.ID]*model.Product{
					productID: {ID: productID, SellerID: sellerID, PriceSatang: 90000, Hidden: test.hidden},
				}},
				&couponFake{}, "test-worker",
			).WithWishlistAudience(
				wishlistersFake{productID: {first, second}},
				flashSaleFinderFake{running.ID: running, cancelled.ID: cancelled, soldOut.ID: soldOut},
				&checkoutUserRepo{user: &model.User{ID: sellerID, SellerStatus: "approved"}},
			)
			if err := worker.deliver(context.Background(), test.event); err != nil {
				t.Fatalf("deliver: %v", err)
			}
			if len(notifications.created) != test.sent {
				t.Fatalf("sent %d, want %d", len(notifications.created), test.sent)
			}
			for _, sent := range notifications.created {
				if sent.UserID == follower {
					t.Fatal("followers are not the audience of wishlist deals")
				}
			}
			if test.sent > 0 && test.event.Type == model.NotificationTypePriceDrop &&
				notifications.created[0].DedupeKey != "price_drop:"+productID.Hex()+":2026-12-09:"+notifications.created[0].UserID.Hex() {
				t.Fatalf("price drops dedupe per product and day, got %q", notifications.created[0].DedupeKey)
			}
		})
	}
}

func TestWishlistDealsHaveTheirOwnPushSetting(t *testing.T) {
	prefs := model.DefaultNotificationPreferences()
	if !prefs.WishlistDeals || !prefs.Allows(model.NotificationTypePriceDrop) {
		t.Fatal("wishlist deals push by default")
	}
	prefs.WishlistDeals = false
	if prefs.Allows(model.NotificationTypePriceDrop) || prefs.Allows(model.NotificationTypeWishlistFlashSale) {
		t.Fatal("the wishlist_deals switch controls both deal types")
	}
	if !prefs.Allows(model.NotificationTypeBackInStock) {
		t.Fatal("stock alerts are a separate switch")
	}
}

func TestWishlistDealsSkipSellersWhoCannotSell(t *testing.T) {
	sellerID, productID := model.NewID(), model.NewID()
	for name, seller := range map[string]*model.User{
		"banned":     {ID: sellerID, SellerStatus: "approved", Banned: true},
		"unapproved": {ID: sellerID, SellerStatus: "pending"},
		"missing":    nil,
	} {
		t.Run(name, func(t *testing.T) {
			notifications := &notificationFake{}
			worker := NewNotificationFanoutWorker(nil, notifications, newSellerProfileFake(sellerID),
				&checkoutProductRepo{products: map[model.ID]*model.Product{productID: {ID: productID, PriceSatang: 900}}},
				&couponFake{}, "test-worker",
			).WithWishlistAudience(wishlistersFake{productID: {model.NewID()}}, flashSaleFinderFake{}, &checkoutUserRepo{user: seller})
			if err := worker.deliver(context.Background(), &model.NotificationOutboxEvent{
				EventKey: "price_drop:x", SellerID: sellerID, Type: model.NotificationTypePriceDrop,
				Data: map[string]string{"product_id": productID.Hex(), "price_satang": "900", "drop_date": "2026-12-09"},
			}); err != nil {
				t.Fatalf("deliver: %v", err)
			}
			if len(notifications.created) != 0 {
				t.Fatalf("sent %d alerts for a seller who cannot sell", len(notifications.created))
			}
		})
	}
}
