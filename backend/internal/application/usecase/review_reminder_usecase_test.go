package usecase

import (
	"context"
	"slices"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

type reminderOrdersFake struct {
	due      []model.Order
	before   time.Time
	reviewed []model.ID
	decided  []model.ID
}

func (f *reminderOrdersFake) Due(_ context.Context, before time.Time, limit int) ([]model.Order, error) {
	f.before = before
	return f.due[:min(limit, len(f.due))], nil
}

func (f *reminderOrdersFake) Reviewed(_ context.Context, _ model.ID, ids []model.ID) ([]model.ID, error) {
	return slices.DeleteFunc(slices.Clone(ids), func(id model.ID) bool { return !slices.Contains(f.reviewed, id) }), nil
}

func (f *reminderOrdersFake) MarkDecided(_ context.Context, id model.ID) error {
	f.decided = append(f.decided, id)
	return nil
}

type reminderProductsFake []model.Product

func (f reminderProductsFake) FindByIDs(_ context.Context, ids []model.ID) ([]model.Product, error) {
	var found []model.Product
	for _, product := range f {
		if slices.Contains(ids, product.ID) {
			found = append(found, product)
		}
	}
	return found, nil
}

type reminderPreferencesFake struct{ off model.ID }

func (f reminderPreferencesFake) Get(_ context.Context, userID model.ID) (model.NotificationPreferences, error) {
	preferences := model.DefaultNotificationPreferences()
	preferences.ReviewReminders = userID != f.off
	return preferences, nil
}

func TestReviewRemindersAskOnceAboutWhatIsNotReviewed(t *testing.T) {
	mug, lamp, gone := model.NewID(), model.NewID(), model.NewID()
	off := model.NewID()
	order := func(customer model.ID, status string, refunded int64, products ...model.ID) model.Order {
		order := model.Order{ID: model.NewID(), CustomerID: customer, Status: status, RefundedSatang: refunded}
		for _, id := range products {
			order.Items = append(order.Items, model.CartItem{ProductID: id})
		}
		return order
	}
	for _, test := range []struct {
		name     string
		order    model.Order
		reviewed []model.ID
		want     string
	}{
		{"two products, one bought twice", order(model.NewID(), "delivered", 0, lamp, mug, lamp), nil,
			"How do you like Lamp and 1 more? Your review helps other shoppers."},
		{"one reviewed", order(model.NewID(), "delivered", 0, mug, lamp), []model.ID{mug},
			"How do you like Lamp? Your review helps other shoppers."},
		{"all reviewed", order(model.NewID(), "delivered", 0, mug), []model.ID{mug}, ""},
		{"no longer sold", order(model.NewID(), "delivered", 0, gone), nil, ""},
		{"refunded", order(model.NewID(), "refunded", 0, mug), nil, ""},
		{"partly refunded", order(model.NewID(), "delivered", 100, mug), nil, ""},
		{"switched off", order(off, "delivered", 0, mug), nil, ""},
	} {
		t.Run(test.name, func(t *testing.T) {
			orders := &reminderOrdersFake{due: []model.Order{test.order}, reviewed: test.reviewed}
			notifications := &notificationFake{}
			uc := NewReviewReminderUsecase(orders, reminderProductsFake{{ID: mug, Name: "Mug"}, {ID: lamp, Name: "Lamp"}},
				reminderPreferencesFake{off: off}, notifications, 72*time.Hour, unobserved{})
			now := time.Date(2026, 12, 26, 12, 0, 0, 0, time.UTC)
			uc.now = func() time.Time { return now }
			handled, err := uc.Remind(t.Context(), 10)
			if err != nil || handled != 1 || !slices.Equal(orders.decided, []model.ID{test.order.ID}) {
				t.Fatalf("handled %d, decided %v, err %v", handled, orders.decided, err)
			}
			if !orders.before.Equal(now.Add(-72 * time.Hour)) {
				t.Fatalf("asked for orders before %s", orders.before)
			}
			got := ""
			if len(notifications.created) == 1 {
				got = notifications.created[0].Body
			}
			if got != test.want || len(notifications.created) > 1 {
				t.Fatalf("notified %+v, want %q", notifications.created, test.want)
			}
		})
	}
}
