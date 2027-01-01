package usecase

import (
	"context"
	"slices"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

type reminderCartsFake struct {
	due     []model.Cart
	before  time.Time
	decided []model.ID
}

func (f *reminderCartsFake) Due(_ context.Context, before time.Time, limit int) ([]model.Cart, error) {
	f.before = before
	return f.due[:min(limit, len(f.due))], nil
}

func (f *reminderCartsFake) MarkDecided(_ context.Context, cart *model.Cart) error {
	f.decided = append(f.decided, cart.ID)
	return nil
}

type cartPreferencesFake struct{ off model.ID }

func (f cartPreferencesFake) Get(_ context.Context, userID model.ID) (model.NotificationPreferences, error) {
	preferences := model.DefaultNotificationPreferences()
	preferences.CartReminders = userID != f.off
	return preferences, nil
}

func TestCartRemindersNameOnlyWhatCanBeBought(t *testing.T) {
	open, closed, off := model.NewID(), model.NewID(), model.NewID()
	lamp := model.Product{ID: model.NewID(), SellerID: open, Name: "Lamp", Stock: 3}
	mug := model.Product{ID: model.NewID(), SellerID: open, Name: "Mug", Stock: 1}
	soldOut := model.Product{ID: model.NewID(), SellerID: open, Name: "Vase"}
	away := model.Product{ID: model.NewID(), SellerID: closed, Name: "Tent", Stock: 5}
	shirt := model.Product{ID: model.NewID(), SellerID: open, Name: "Shirt", Stock: 9, Variants: []model.ProductVariant{
		{ID: "red", Active: true, Stock: 2}, {ID: "blue", Active: true}, {ID: "old", Stock: 7},
	}}
	line := func(id model.ID, variant string) model.CartItem {
		return model.CartItem{ProductID: id, VariantID: variant, Quantity: 1}
	}
	for _, test := range []struct {
		name  string
		user  model.ID
		items []model.CartItem
		want  string
	}{
		{"one product", model.NewID(), []model.CartItem{line(lamp.ID, "")}, "Lamp is still in your cart."},
		{"two, in the cart's order", model.NewID(), []model.CartItem{line(mug.ID, ""), line(lamp.ID, "")},
			"Mug and 1 more are still in your cart."},
		{"the sold-out, hidden and closed ones are left out", model.NewID(),
			[]model.CartItem{line(soldOut.ID, ""), line(model.NewID(), ""), line(away.ID, ""), line(lamp.ID, "")},
			"Lamp is still in your cart."},
		{"a product counts once", model.NewID(), []model.CartItem{line(shirt.ID, "red"), line(shirt.ID, "blue")},
			"Shirt is still in your cart."},
		{"variants that cannot be bought", model.NewID(), []model.CartItem{line(shirt.ID, "blue"), line(shirt.ID, "old")}, ""},
		{"nothing left to buy", model.NewID(), []model.CartItem{line(soldOut.ID, "")}, ""},
		{"switched off", off, []model.CartItem{line(lamp.ID, "")}, ""},
	} {
		t.Run(test.name, func(t *testing.T) {
			cart := model.Cart{ID: model.NewID(), UserID: test.user, Items: test.items, Version: 4}
			carts, notifications := &reminderCartsFake{due: []model.Cart{cart}}, &notificationFake{}
			uc := NewCartReminderUsecase(carts, reminderProductsFake{lamp, mug, soldOut, away, shirt},
				shippingRatesFake{rates: map[model.ID]model.ShippingRate{closed: {HolidayUntil: "2999-01-01"}}},
				cartPreferencesFake{off: off}, notifications, 72*time.Hour, unobserved{})
			now := time.Date(2027, 1, 1, 12, 0, 0, 0, time.UTC)
			uc.now = func() time.Time { return now }
			handled, err := uc.Remind(t.Context(), 10)
			if err != nil || handled != 1 || !slices.Equal(carts.decided, []model.ID{cart.ID}) {
				t.Fatalf("handled %d, decided %v, err %v", handled, carts.decided, err)
			}
			if !carts.before.Equal(now.Add(-72 * time.Hour)) {
				t.Fatalf("asked for carts left before %s", carts.before)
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
