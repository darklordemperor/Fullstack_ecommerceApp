package usecase

import (
	"context"
	"errors"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type stockAlertFake struct {
	domain.StockAlertRepository
	saved   *model.StockAlert
	changes []model.LowStockChange
	handled []model.LowStockChange
	markErr error
}

func (f *stockAlertFake) Set(_ context.Context, alert *model.StockAlert) error {
	f.saved = alert
	return nil
}

func (f *stockAlertFake) Changes(context.Context, int) ([]model.LowStockChange, error) {
	return f.changes, nil
}

func (f *stockAlertFake) MarkHandled(_ context.Context, change model.LowStockChange) error {
	if f.markErr != nil {
		return f.markErr
	}
	f.handled = append(f.handled, change)
	return nil
}

func TestStockAlertIsForTheSellersOwnProduct(t *testing.T) {
	seller, mug := model.NewID(), model.NewID()
	alerts := &stockAlertFake{}
	uc := NewStockAlertUsecase(alerts, restockProductsFake{mug: {ID: mug, SellerID: seller}}, &notificationFake{})
	for _, threshold := range []int{0, -1, model.MaxStockAlertThreshold + 1} {
		if _, err := uc.Set(t.Context(), seller, mug, threshold); !errors.Is(err, domain.ErrInvalidStockAlert) {
			t.Errorf("threshold %d: %v", threshold, err)
		}
	}
	if _, err := uc.Set(t.Context(), model.NewID(), mug, 5); !errors.Is(err, domain.ErrNotFound) {
		t.Errorf("another shop's product: %v", err)
	}
	if _, err := uc.Set(t.Context(), seller, model.NewID(), 5); !errors.Is(err, domain.ErrNotFound) {
		t.Errorf("a missing product: %v", err)
	}
	if alerts.saved != nil {
		t.Fatalf("a refused limit was saved: %+v", alerts.saved)
	}
	if alert, err := uc.Set(t.Context(), seller, mug, 5); err != nil || alert.Threshold != 5 || alerts.saved != alert {
		t.Errorf("own product: %+v, %v", alert, err)
	}
}

func TestLowStockSweepReportsOnlyFreshLines(t *testing.T) {
	seller := model.NewID()
	line := func(id string, stock int) model.LowStockLine {
		return model.LowStockLine{VariantID: id, Name: id, Stock: stock}
	}
	shirt := model.LowStockChange{
		AlertID: model.NewID(), SellerID: seller, ProductID: model.NewID(), ProductName: "Shirt", Revision: 4,
		Low:   []model.LowStockLine{line("S", 1), line("M", 2), line("L", 0), line("XL", 3), line("XXL", 3)},
		Fresh: []model.LowStockLine{line("M", 2), line("L", 0), line("XL", 3), line("XXL", 3)},
	}
	mug := model.LowStockChange{
		AlertID: model.NewID(), SellerID: seller, ProductName: "Mug",
		Low: []model.LowStockLine{{Stock: 3}}, Fresh: []model.LowStockLine{{Stock: 3}},
	}
	refilled := model.LowStockChange{AlertID: model.NewID(), SellerID: seller, ProductName: "Rug", Revision: 1}
	alerts := &stockAlertFake{changes: []model.LowStockChange{shirt, mug, refilled}}
	notifications := &notificationFake{}
	uc := NewStockAlertUsecase(alerts, nil, notifications)

	handled, err := uc.NotifyLowStock(t.Context(), 10)
	if err != nil || handled != 3 || len(alerts.handled) != 3 || len(notifications.created) != 2 {
		t.Fatalf("handled %d (%d marked), %d notifications, err %v", handled, len(alerts.handled), len(notifications.created), err)
	}
	for i, want := range []string{"Shirt: M 2, L 0, XL 3, +1 left.", "Mug: 3 left."} {
		if got := notifications.created[i]; got.Body != want || got.UserID != seller || got.Type != model.NotificationTypeLowStock {
			t.Errorf("notification %d = %+v, want %q", i, got, want)
		}
	}

	// A crash before the change is marked repeats it with the same key, which
	// the notification store drops.
	alerts.markErr = errors.New("down")
	if handled, err := uc.NotifyLowStock(t.Context(), 10); err == nil || handled != 0 {
		t.Fatalf("failed sweep = %d, %v", handled, err)
	}
	if again := notifications.created[2].DedupeKey; again != notifications.created[0].DedupeKey {
		t.Errorf("dedupe keys differ: %s and %s", again, notifications.created[0].DedupeKey)
	}
}
