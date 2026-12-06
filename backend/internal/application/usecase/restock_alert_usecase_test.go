package usecase

import (
	"context"
	"errors"
	"slices"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestRestockAlertSubscribeOnlyForSoldOutProducts(t *testing.T) {
	soldOut, inStock := model.NewID(), model.NewID()
	alerts := newRestockAlertFake()
	products := restockProductsFake{
		soldOut: {ID: soldOut, SellerID: model.NewID(), Name: "Serum", Stock: 0},
		inStock: {ID: inStock, SellerID: model.NewID(), Name: "Watch", Stock: 4},
	}
	alertsUsecase := NewRestockAlertUsecase(alerts, products, &notificationFake{})
	customer := model.NewID()

	status, err := alertsUsecase.Subscribe(t.Context(), customer, soldOut)
	if err != nil || !status.Subscribed {
		t.Fatalf("subscribe sold out = %+v, %v", status, err)
	}
	if alert := alerts.byKey[restockKey(customer, soldOut)]; alert.SellerID != products[soldOut].SellerID ||
		alert.Status != model.RestockAlertWaiting {
		t.Fatalf("stored alert = %+v", alert)
	}
	if _, err := alertsUsecase.Subscribe(t.Context(), customer, inStock); !errors.Is(err, domain.ErrProductInStock) {
		t.Fatalf("subscribe in stock error = %v, want ErrProductInStock", err)
	}
	if _, err := alertsUsecase.Subscribe(t.Context(), customer, model.NewID()); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("subscribe missing product error = %v, want ErrNotFound", err)
	}

	status, err = alertsUsecase.Unsubscribe(t.Context(), customer, soldOut)
	if err != nil || status.Subscribed {
		t.Fatalf("unsubscribe = %+v, %v", status, err)
	}
	if status, _ := alertsUsecase.Status(t.Context(), customer, soldOut); status.Subscribed {
		t.Fatal("status should be unsubscribed")
	}
}

func TestRestockAlertSweepNotifiesOncePerCycle(t *testing.T) {
	serum, watch := model.NewID(), model.NewID()
	alerts := newRestockAlertFake()
	products := restockProductsFake{
		serum: {ID: serum, Name: "Serum", Stock: 0},
		watch: {ID: watch, Name: "Watch", Stock: 0},
	}
	alerts.products = products
	notifications := &notificationFake{}
	alertsUsecase := NewRestockAlertUsecase(alerts, products, notifications)
	first, second := model.NewID(), model.NewID()
	for _, subscription := range []struct{ user, product model.ID }{{first, serum}, {second, serum}, {first, watch}} {
		if _, err := alertsUsecase.Subscribe(t.Context(), subscription.user, subscription.product); err != nil {
			t.Fatalf("subscribe: %v", err)
		}
	}

	products[serum].Stock = 5 // the serum is back; the watch stays sold out
	notified, err := alertsUsecase.NotifyRestocked(t.Context(), 10)
	if err != nil || notified != 2 || len(notifications.created) != 2 {
		t.Fatalf("sweep = %d, %v; notifications %+v", notified, err, notifications.created)
	}
	for _, notification := range notifications.created {
		if notification.Type != model.NotificationTypeBackInStock ||
			notification.Data["product_id"] != serum.Hex() ||
			notification.DedupeKey == "" || !slices.Contains([]model.ID{first, second}, notification.UserID) {
			t.Fatalf("notification = %+v", notification)
		}
	}
	if alerts.byKey[restockKey(first, watch)].Status != model.RestockAlertWaiting {
		t.Fatal("the watch alert should still wait")
	}
	if status, _ := alertsUsecase.Status(t.Context(), first, serum); status.Subscribed {
		t.Fatal("a notified alert is no longer a subscription")
	}

	if notified, _ := alertsUsecase.NotifyRestocked(t.Context(), 10); notified != 0 || len(notifications.created) != 2 {
		t.Fatalf("second sweep notified %d again", notified)
	}

	// Sold out again: subscribing starts a new cycle with its own dedupe key.
	products[serum].Stock = 0
	time.Sleep(time.Millisecond)
	if _, err := alertsUsecase.Subscribe(t.Context(), first, serum); err != nil {
		t.Fatalf("resubscribe: %v", err)
	}
	products[serum].Stock = 1
	if notified, _ := alertsUsecase.NotifyRestocked(t.Context(), 10); notified != 1 || len(notifications.created) != 3 {
		t.Fatalf("new cycle notified %d", notified)
	}
	if notifications.created[2].DedupeKey == notifications.created[0].DedupeKey ||
		notifications.created[2].DedupeKey == notifications.created[1].DedupeKey {
		t.Fatal("a new cycle must not reuse a dedupe key")
	}
}

func TestRestockAlertKeepsWaitingWhenTheNotificationFails(t *testing.T) {
	serum := model.NewID()
	alerts := newRestockAlertFake()
	products := restockProductsFake{serum: {ID: serum, Name: "Serum", Stock: 0}}
	alerts.products = products
	alertsUsecase := NewRestockAlertUsecase(alerts, products, failingNotifications{&notificationFake{}})
	customer := model.NewID()
	if _, err := alertsUsecase.Subscribe(t.Context(), customer, serum); err != nil {
		t.Fatalf("subscribe: %v", err)
	}
	products[serum].Stock = 2

	if _, err := alertsUsecase.NotifyRestocked(t.Context(), 10); err == nil {
		t.Fatal("expected the notification failure")
	}
	if alerts.byKey[restockKey(customer, serum)].Status != model.RestockAlertWaiting {
		t.Fatal("the alert must stay waiting so the next sweep retries it")
	}
}

type restockProductsFake map[model.ID]*model.Product

func (f restockProductsFake) FindByID(_ context.Context, id model.ID) (*model.Product, error) {
	return f[id], nil
}

func (f restockProductsFake) FindByIDs(_ context.Context, ids []model.ID) ([]model.Product, error) {
	products := []model.Product{}
	for _, id := range ids {
		if product := f[id]; product != nil {
			products = append(products, *product)
		}
	}
	return products, nil
}

type restockAlertFake struct {
	byKey    map[string]*model.RestockAlert
	products restockProductsFake
}

func newRestockAlertFake() *restockAlertFake {
	return &restockAlertFake{byKey: map[string]*model.RestockAlert{}}
}

func restockKey(userID, productID model.ID) string { return userID.Hex() + "/" + productID.Hex() }

func (f *restockAlertFake) Subscribe(_ context.Context, alert *model.RestockAlert) error {
	key := restockKey(alert.UserID, alert.ProductID)
	if existing := f.byKey[key]; existing != nil {
		alert.ID = existing.ID
	} else if alert.ID.IsZero() {
		alert.ID = model.NewID()
	}
	stored := *alert
	f.byKey[key] = &stored
	return nil
}

func (f *restockAlertFake) Unsubscribe(_ context.Context, userID, productID model.ID) error {
	delete(f.byKey, restockKey(userID, productID))
	return nil
}

func (f *restockAlertFake) Find(_ context.Context, userID, productID model.ID) (*model.RestockAlert, error) {
	if alert := f.byKey[restockKey(userID, productID)]; alert != nil {
		copied := *alert
		return &copied, nil
	}
	return nil, nil
}

// Due needs the products to check stock; the use case under test reads the
// same map through restockProductsFake.
func (f *restockAlertFake) Due(_ context.Context, limit int) ([]model.RestockAlert, error) {
	due := []model.RestockAlert{}
	for _, alert := range f.byKey {
		if alert.Status == model.RestockAlertWaiting && f.products != nil {
			if product := f.products[alert.ProductID]; product != nil && product.Stock > 0 && len(due) < limit {
				due = append(due, *alert)
			}
		}
	}
	return due, nil
}

func (f *restockAlertFake) MarkNotified(_ context.Context, id model.ID, subscribedAt, at time.Time) error {
	for _, alert := range f.byKey {
		if alert.ID == id && alert.Status == model.RestockAlertWaiting && alert.SubscribedAt.Equal(subscribedAt) {
			alert.Status = model.RestockAlertNotified
			alert.NotifiedAt = &at
		}
	}
	return nil
}

func (f *restockAlertFake) DemandBySeller(
	context.Context, model.ID, model.PageRequest,
) ([]model.RestockDemand, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

type failingNotifications struct{ *notificationFake }

func (failingNotifications) CreateMany(context.Context, []model.AppNotification) error {
	return errors.New("notification store unavailable")
}
