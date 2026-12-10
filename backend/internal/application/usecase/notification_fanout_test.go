package usecase

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestNotificationFanoutDeliversOnlyToOptedInFollowers(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	productID := model.NewID()
	optedIn := model.NewID()
	optedOut := model.NewID()
	profiles := newSellerProfileFake(sellerID)
	profiles.follows["in"] = model.SellerFollow{
		UserID:               optedIn,
		SellerID:             sellerID,
		NotificationsEnabled: true,
	}
	profiles.follows["out"] = model.SellerFollow{
		UserID:               optedOut,
		SellerID:             sellerID,
		NotificationsEnabled: false,
	}
	notifications := &notificationFake{}
	worker := NewNotificationFanoutWorker(
		nil,
		notifications,
		profiles,
		&checkoutProductRepo{products: map[model.ID]*model.Product{
			productID: {ID: productID, SellerID: sellerID},
		}},
		&couponFake{},
		"test-worker",
	)
	event := &model.NotificationOutboxEvent{
		EventKey: "product:" + productID.Hex() + ":published",
		SellerID: sellerID,
		Type:     model.NotificationTypeProduct,
		Title:    "New product",
		Body:     "Desk lamp",
		Data:     map[string]string{"product_id": productID.Hex()},
	}
	if err := worker.deliver(context.Background(), event); err != nil {
		t.Fatalf("fanout failed: %v", err)
	}
	if len(notifications.created) != 1 {
		t.Fatalf("expected one opted-in recipient, got %d", len(notifications.created))
	}
	got := notifications.created[0]
	if got.UserID != optedIn ||
		got.DedupeKey != event.EventKey+":"+optedIn.Hex() {
		t.Fatalf("unexpected notification: %+v", got)
	}
}

func TestProductPublicationEnqueuesFollowerFanout(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	outbox := &notificationOutboxFake{}
	workerRepo := &checkoutProductRepo{
		products: map[model.ID]*model.Product{},
	}
	products := NewProductUsecase(
		workerRepo,
		&checkoutUserRepo{user: &model.User{
			ID: sellerID, ShopName: "Ada Shop", SellerStatus: "approved",
		}},
	).WithFollowerFanout(outbox, checkoutTx{})

	product, err := products.Create(
		context.Background(),
		sellerID,
		model.ProductRequest{
			Name:        "Desk lamp",
			Description: "Warm adjustable light",
			Price:       499,
			Stock:       10,
			Category:    "Home",
		},
	)
	if err != nil {
		t.Fatalf("publish product: %v", err)
	}
	if len(outbox.events) != 1 {
		t.Fatalf("expected one product fanout event, got %d", len(outbox.events))
	}
	event := outbox.events[0]
	if event.Type != model.NotificationTypeProduct ||
		event.EventKey != "product:"+product.ID.Hex()+":published" ||
		event.SellerID != sellerID {
		t.Fatalf("unexpected product fanout event: %+v", event)
	}
}

func TestNotificationFanoutSkipsDeletedProduct(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	customerID := model.NewID()
	productID := model.NewID()
	profiles := newSellerProfileFake(sellerID)
	profiles.follows["in"] = model.SellerFollow{
		UserID:               customerID,
		SellerID:             sellerID,
		NotificationsEnabled: true,
	}
	notifications := &notificationFake{}
	worker := NewNotificationFanoutWorker(
		nil,
		notifications,
		profiles,
		&checkoutProductRepo{products: map[model.ID]*model.Product{}},
		&couponFake{},
		"test-worker",
	)
	if err := worker.deliver(context.Background(), &model.NotificationOutboxEvent{
		EventKey: "product:" + productID.Hex() + ":published",
		SellerID: sellerID,
		Type:     model.NotificationTypeProduct,
		Data:     map[string]string{"product_id": productID.Hex()},
	}); err != nil {
		t.Fatalf("fanout failed: %v", err)
	}
	if len(notifications.created) != 0 {
		t.Fatalf("deleted products must not fan out, got %d notifications",
			len(notifications.created))
	}
}

func TestNotificationFanoutSkipsSuspendedSeller(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	customerID := model.NewID()
	productID := model.NewID()
	profiles := newSellerProfileFake(sellerID)
	profiles.profile.Status = model.SellerProfileStatusSuspended
	profiles.follows["in"] = model.SellerFollow{
		UserID: customerID, SellerID: sellerID, NotificationsEnabled: true,
	}
	notifications := &notificationFake{}
	worker := NewNotificationFanoutWorker(
		nil,
		notifications,
		profiles,
		&checkoutProductRepo{products: map[model.ID]*model.Product{
			productID: {ID: productID, SellerID: sellerID},
		}},
		&couponFake{},
		"test-worker",
	)

	if err := worker.deliver(context.Background(), &model.NotificationOutboxEvent{
		EventKey: "product:" + productID.Hex() + ":published",
		SellerID: sellerID,
		Type:     model.NotificationTypeProduct,
		Data:     map[string]string{"product_id": productID.Hex()},
	}); err != nil {
		t.Fatalf("fanout failed: %v", err)
	}
	if len(notifications.created) != 0 {
		t.Fatalf("suspended sellers must not fan out notifications")
	}
}

func TestFanoutFailureRetriesWithBackoffThenDeadLetters(t *testing.T) {
	outbox := &notificationOutboxFake{}
	var outcomes []string
	worker := NewNotificationFanoutWorker(outbox, nil, nil, nil, nil, "worker-1").
		WithObserver(func(result string) { outcomes = append(outcomes, result) })
	retrying := &model.NotificationOutboxEvent{ID: model.NewID(), Attempts: 3}
	before := time.Now().UTC()

	worker.recordFailure(context.Background(), retrying, errors.New("mongo unavailable"))
	if len(outbox.failed) != 1 || len(outbox.dead) != 0 {
		t.Fatalf("an event with attempts left must be retried: failed %v dead %v", outbox.failed, outbox.dead)
	}
	if wait := outbox.retryAt[0].Sub(before); wait < 8*time.Second || wait > 9*time.Second {
		t.Fatalf("third retry after %v, want 2^3 seconds", wait)
	}

	exhausted := &model.NotificationOutboxEvent{ID: model.NewID(), Attempts: notificationOutboxMaxAttempts}
	worker.recordFailure(context.Background(), exhausted, errors.New("still broken"))
	if len(outbox.dead) != 1 || outbox.dead[0] != exhausted.ID || len(outbox.failed) != 1 {
		t.Fatalf("an exhausted event must be dead-lettered, not retried: failed %v dead %v", outbox.failed, outbox.dead)
	}
	if strings.Join(outcomes, ",") != "failed,dead" {
		t.Fatalf("observed %v", outcomes)
	}
}
