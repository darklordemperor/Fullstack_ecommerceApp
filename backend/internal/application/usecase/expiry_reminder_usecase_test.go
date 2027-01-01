package usecase

import (
	"context"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

type expiringFake struct {
	customers []model.ID
	ending    []model.ID
	until     time.Time
	marked    []model.ID
}

func (f *expiringFake) CustomersWithExpiringPoints(context.Context, time.Time, int) ([]model.ID, error) {
	return f.customers, nil
}

func (f *expiringFake) MarkPoints(_ context.Context, userID model.ID, until time.Time) error {
	f.marked, f.until = append(f.marked, userID), until
	return nil
}

func (f *expiringFake) CustomersWithEndingVouchers(context.Context, time.Time, int) ([]model.ID, error) {
	return f.customers, nil
}

func (f *expiringFake) EndingVouchers(context.Context, model.ID, time.Time) ([]model.ID, error) {
	return f.ending, nil
}

func (f *expiringFake) MarkVouchers(_ context.Context, _ model.ID, coupons []model.ID) error {
	f.marked = append(f.marked, coupons...)
	return nil
}

type openLotsFake []model.PointLot

func (f openLotsFake) OpenLots(context.Context, model.ID, time.Time) ([]model.PointLot, error) {
	return f, nil
}

type walletFake []model.WalletVoucher

func (f walletFake) List(context.Context, model.ID) ([]model.WalletVoucher, error) { return f, nil }

type expiryPreferencesFake struct{ off bool }

func (f expiryPreferencesFake) Get(context.Context, model.ID) (model.NotificationPreferences, error) {
	preferences := model.DefaultNotificationPreferences()
	preferences.ExpiryReminders = !f.off
	return preferences, nil
}

func TestPointsReminderNamesEverythingThatExpiresSoon(t *testing.T) {
	now := time.Date(2027, 1, 1, 12, 0, 0, 0, time.UTC)
	day := 24 * time.Hour
	lots := openLotsFake{
		{ID: model.NewID(), Left: 20, ExpiresAt: now.Add(10 * day)},
		{ID: model.NewID(), Left: 5, ExpiresAt: now.Add(29 * day)},
		{ID: model.NewID(), Left: 100, ExpiresAt: now.Add(60 * day)},
	}
	for name, off := range map[string]bool{"wanted": false, "switched off": true} {
		t.Run(name, func(t *testing.T) {
			found, notifications := &expiringFake{customers: []model.ID{model.NewID()}}, &notificationFake{}
			uc := NewExpiryReminderUsecase(found, lots, walletFake{}, expiryPreferencesFake{off}, notifications, unobserved{})
			uc.now = func() time.Time { return now }
			if count, err := uc.RemindPoints(t.Context(), 10); err != nil || count != 1 {
				t.Fatalf("decided %d, %v", count, err)
			}
			if len(found.marked) != 1 || !found.until.Equal(now.Add(30*day)) {
				t.Fatalf("marked %v until %v", found.marked, found.until)
			}
			if off {
				if len(notifications.created) != 0 {
					t.Fatalf("reminded although switched off: %+v", notifications.created)
				}
				return
			}
			if len(notifications.created) != 1 || notifications.created[0].Data["points"] != "25" ||
				notifications.created[0].Data["day"] != "2027-01-11" {
				t.Fatalf("reminder = %+v", notifications.created)
			}
		})
	}
}

func TestVoucherReminderNamesOnlyUsableOnes(t *testing.T) {
	now := time.Date(2027, 1, 1, 12, 0, 0, 0, time.UTC)
	voucher := func(code, state string) model.WalletVoucher {
		return model.WalletVoucher{
			ShopVoucher: model.ShopVoucher{ID: model.NewID(), Code: code, EndsAt: now.Add(24 * time.Hour)},
			ShopName:    "Demo shop", State: state,
		}
	}
	ready, second := voucher("FIRST", model.WalletVoucherReady), voucher("SECOND", model.WalletVoucherReady)
	later, used := voucher("LATER", model.WalletVoucherReady), voucher("USED", model.WalletVoucherUsed)
	wallet := walletFake{ready, second, later, used}
	for _, test := range []struct {
		name   string
		ending []model.ID
		want   string
	}{
		{"one", []model.ID{ready.ID, used.ID}, "FIRST from Demo shop ends on 2027-01-02."},
		{"several", []model.ID{ready.ID, second.ID}, "FIRST from Demo shop ends on 2027-01-02, and 1 more end soon."},
		{"only a used one", []model.ID{used.ID}, ""},
	} {
		t.Run(test.name, func(t *testing.T) {
			found := &expiringFake{customers: []model.ID{model.NewID()}, ending: test.ending}
			notifications := &notificationFake{}
			uc := NewExpiryReminderUsecase(found, openLotsFake{}, append(walletFake{}, wallet...),
				expiryPreferencesFake{}, notifications, unobserved{})
			uc.now = func() time.Time { return now }
			if _, err := uc.RemindVouchers(t.Context(), 10); err != nil {
				t.Fatal(err)
			}
			if len(found.marked) != len(test.ending) {
				t.Fatalf("marked %v, want %v", found.marked, test.ending)
			}
			body := ""
			if len(notifications.created) > 0 {
				body = notifications.created[0].Body
			}
			if body != test.want {
				t.Fatalf("reminder %q, want %q", body, test.want)
			}
		})
	}
}
