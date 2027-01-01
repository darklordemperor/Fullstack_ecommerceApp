package usecase

import (
	"context"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

type shipAlertFake struct {
	orders []model.Order
}

func (f *shipAlertFake) Due(
	_ context.Context, alert, day string, placedBefore time.Time, _ int,
) ([]model.Order, error) {
	due := []model.Order{}
	for _, order := range f.orders {
		if order.ShipAlert == alert && order.ShipBy <= day && order.CreatedAt.Before(placedBefore) {
			due = append(due, order)
		}
	}
	return due, nil
}

func (f *shipAlertFake) CountDue(_ context.Context, seller model.ID, day string) (int64, error) {
	count := int64(0)
	for _, order := range f.orders {
		if order.SellerID == seller && order.ShipBy <= day && order.AwaitsShipping() {
			count++
		}
	}
	return count, nil
}

func (f *shipAlertFake) SetNext(_ context.Context, ids []model.ID, next string) error {
	for i := range f.orders {
		for _, id := range ids {
			if f.orders[i].ID == id {
				f.orders[i].ShipAlert = next
			}
		}
	}
	return nil
}

func TestShipAlertsGoToTheShopFirstAndThenTheCustomer(t *testing.T) {
	// 9 in the morning of 5 January in Bangkok.
	morning := time.Date(2027, 1, 5, 2, 0, 0, 0, time.UTC)
	shop := model.NewID()
	order := func(status, shipBy string, placed time.Time) model.Order {
		return model.Order{
			ID: model.NewID(), SellerID: shop, CustomerID: model.NewID(), SellerName: "Lamp Shop", Status: status,
			PaymentStatus: model.PaymentStatusPaid, ShipBy: shipBy, ShipAlert: model.ShipAlertShop, CreatedAt: placed,
		}
	}
	before := morning.AddDate(0, 0, -2)
	orders := &shipAlertFake{orders: []model.Order{
		order(model.OrderStatusPaid, "2027-01-05", before),
		order(model.OrderStatusProcessing, "2027-01-05", before),
		order(model.OrderStatusShipped, "2027-01-05", before),
		order(model.OrderStatusPaid, "2027-01-06", before),
		order(model.OrderStatusPaid, "2027-01-05", morning.Add(-time.Hour)), // placed today
	}}
	notes := &notificationFake{}
	usecase := NewShipAlertUsecase(orders, notes, unobserved{})
	at := func(now time.Time) {
		t.Helper()
		usecase.now = func() time.Time { return now }
		if _, err := usecase.AlertShops(context.Background(), 10); err != nil {
			t.Fatal(err)
		}
		if _, err := usecase.AlertCustomers(context.Background(), 10); err != nil {
			t.Fatal(err)
		}
	}

	at(morning.Add(-time.Minute))
	if len(notes.created) != 0 {
		t.Fatalf("nobody is told at night: %+v", notes.created)
	}
	at(morning)
	if len(notes.created) != 1 || notes.created[0].UserID != shop || notes.created[0].Data["orders"] != "3" {
		t.Fatalf("the shop should hear of its three orders: %+v", notes.created)
	}
	if orders.orders[2].ShipAlert != "" {
		t.Fatal("a shipped order needs no alert")
	}

	// The shop ships one of them. The one it got yesterday at 8 is a day old.
	orders.orders[0].Status = model.OrderStatusShipped
	notes.created = nil
	at(morning.AddDate(0, 0, 1))
	late := map[model.ID]bool{}
	for _, note := range notes.created {
		if note.Type == model.NotificationTypeOrderLate {
			late[note.UserID] = true
		}
	}
	if len(late) != 2 || !late[orders.orders[1].CustomerID] || !late[orders.orders[4].CustomerID] {
		t.Fatalf("two customers should hear that it takes longer: %+v", notes.created)
	}
	notes.created = nil
	at(morning.AddDate(0, 0, 1))
	if len(notes.created) != 0 {
		t.Fatalf("told twice: %+v", notes.created)
	}
}
