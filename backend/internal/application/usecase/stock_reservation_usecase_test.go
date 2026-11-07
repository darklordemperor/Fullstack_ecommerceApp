package usecase

import (
	"context"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestExpiredCheckoutReleasesStockAndCancelsOrderIdempotently(t *testing.T) {
	now := time.Now().UTC()
	checkoutID := model.NewID()
	orderID := model.NewID()
	productID := model.NewID()
	checkouts := &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{
		"expired-checkout": {
			ID: checkoutID, Key: "expired-checkout",
			OrderIDs:      []model.ID{orderID},
			PaymentStatus: model.PaymentStatusPending,
			ExpiresAt:     now.Add(-time.Second),
		},
	}}
	orders := &checkoutOrderRepo{orders: []model.Order{{
		ID: orderID, PaymentStatus: model.PaymentStatusPending,
		Status: model.OrderStatusPendingPayment,
	}}}
	products := &checkoutProductRepo{products: map[model.ID]*model.Product{
		productID: {ID: productID, Stock: 0},
	}}
	reservations := &stockReservationFake{items: []model.StockReservation{{
		ID: model.NewID(), CheckoutID: checkoutID, SellerID: model.NewID(), ProductID: productID,
		ProductName: "Keyboard",
		Quantity:    2, Status: model.StockReservationReserved,
		ExpiresAt: now.Add(-time.Second),
	}}}
	coupons := &couponFake{}
	movements := &inventoryMovementFake{}
	usecase := NewStockReservationUsecase(
		reservations, products, checkouts, orders, coupons,
		checkoutTx{}, 24*time.Hour,
	).WithInventoryMovements(movements)

	expired, err := usecase.ExpireCheckout(context.Background(), checkoutID, now)
	if err != nil {
		t.Fatalf("ExpireCheckout returned error: %v", err)
	}
	if !expired {
		t.Fatal("expected checkout to expire")
	}
	expiredAgain, err := usecase.ExpireCheckout(context.Background(), checkoutID, now)
	if err != nil {
		t.Fatalf("second ExpireCheckout returned error: %v", err)
	}
	if expiredAgain {
		t.Fatal("second expiration should be an idempotent no-op")
	}
	if products.products[productID].Stock != 2 ||
		reservations.items[0].Status != model.StockReservationReleased ||
		checkouts.items["expired-checkout"].PaymentStatus != model.PaymentStatusFailed ||
		orders.orders[0].Status != model.OrderStatusCancelled ||
		coupons.releaseCalls != 1 {
		t.Fatalf("unexpected expiration result: stock=%d reservation=%+v checkout=%+v order=%+v coupon releases=%d",
			products.products[productID].Stock,
			reservations.items[0],
			checkouts.items["expired-checkout"],
			orders.orders[0],
			coupons.releaseCalls,
		)
	}
	if len(movements.items) != 1 ||
		movements.items[0].Type != model.InventoryMovementReleased ||
		movements.items[0].Delta != 2 {
		t.Fatalf("unexpected expiration ledger: %+v", movements.items)
	}
}
