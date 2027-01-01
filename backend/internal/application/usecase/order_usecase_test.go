package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestSellerFulfillmentEnforcesOrderedTransitions(t *testing.T) {
	sellerID := model.NewID()
	orderID := model.NewID()
	repo := &checkoutOrderRepo{orders: []model.Order{{
		ID: orderID, SellerID: sellerID, Status: model.OrderStatusPaid,
		PaymentStatus: model.PaymentStatusPaid,
	}}}
	uc := NewOrderUsecase(repo, nil, checkoutTx{})

	if err := uc.UpdateFulfillment(context.Background(), sellerID, orderID, model.FulfillmentRequest{
		Status: model.OrderStatusShipped, TrackingCarrier: "Thailand Post", TrackingNumber: "TH123",
	}); !errors.Is(err, ErrInvalidOrderTransition) {
		t.Fatalf("expected paid -> shipped to be rejected, got %v", err)
	}
	if err := uc.UpdateFulfillment(context.Background(), sellerID, orderID, model.FulfillmentRequest{
		Status: model.OrderStatusProcessing,
	}); err != nil {
		t.Fatalf("paid -> processing: %v", err)
	}
	if err := uc.UpdateFulfillment(context.Background(), sellerID, orderID, model.FulfillmentRequest{
		Status: model.OrderStatusShipped,
	}); !errors.Is(err, ErrInvalidOrderTransition) {
		t.Fatalf("expected tracking fields to be required, got %v", err)
	}
	if err := uc.UpdateFulfillment(context.Background(), sellerID, orderID, model.FulfillmentRequest{
		Status: model.OrderStatusShipped, TrackingCarrier: "Thailand Post", TrackingNumber: "TH123",
	}); err != nil {
		t.Fatalf("processing -> shipped: %v", err)
	}
	if repo.orders[0].TrackingNumber != "TH123" {
		t.Fatalf("tracking was not stored: %+v", repo.orders[0])
	}
}

func TestCustomerConfirmsAShippedOrderOnce(t *testing.T) {
	customerID, orderID := model.NewID(), model.NewID()
	repo := &checkoutOrderRepo{orders: []model.Order{{
		ID: orderID, CustomerID: customerID, SellerID: model.NewID(), Status: model.OrderStatusProcessing,
		PaymentStatus: model.PaymentStatusPaid,
	}}}
	uc := NewOrderUsecase(repo, nil, checkoutTx{})
	if err := uc.ConfirmReceived(context.Background(), customerID, orderID); !errors.Is(err, domain.ErrOrderNotShipped) {
		t.Fatalf("a parcel that was not sent cannot arrive: %v", err)
	}
	repo.orders[0].Status = model.OrderStatusShipped
	for range 2 {
		if err := uc.ConfirmReceived(context.Background(), customerID, orderID); err != nil {
			t.Fatal(err)
		}
		if repo.orders[0].Status != model.OrderStatusDelivered {
			t.Fatalf("status = %s", repo.orders[0].Status)
		}
	}
}

func TestCustomerCheckoutStatusCombinesPaymentAndReservationState(t *testing.T) {
	customerID := model.NewID()
	orderID := model.NewID()
	checkoutID := model.NewID()
	productID := model.NewID()
	now := time.Now().UTC()
	checkouts := &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{
		"status-checkout": {
			ID: checkoutID, UserID: customerID, OrderIDs: []model.ID{orderID},
			PaymentProvider: "stripe", PaymentStatus: model.PaymentStatusPending,
			ExpiresAt: now.Add(10 * time.Minute), UpdatedAt: now,
		},
	}}
	reservations := &stockReservationFake{items: []model.StockReservation{{
		ID: model.NewID(), CheckoutID: checkoutID, ProductID: productID,
		ProductName: "Keyboard", Quantity: 1,
		Status: model.StockReservationReserved,
	}}}
	usecase := NewOrderUsecase(&checkoutOrderRepo{}, nil, checkoutTx{}).
		WithCheckoutStatus(checkouts, reservations)

	status, err := usecase.CustomerCheckoutStatus(
		context.Background(), customerID, orderID,
	)
	if err != nil {
		t.Fatalf("CustomerCheckoutStatus returned error: %v", err)
	}
	if status.PaymentStatus != model.PaymentStatusPending ||
		status.ReservationStatus != model.StockReservationReserved ||
		len(status.Reservations) != 1 ||
		status.Reservations[0].ProductName != "Keyboard" {
		t.Fatalf("unexpected checkout status: %+v", status)
	}
	if _, err := usecase.CustomerCheckoutStatus(
		context.Background(), model.NewID(), orderID,
	); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("another customer should not see status, got %v", err)
	}
}

func TestCustomerCannotReadAnotherCustomersOrder(t *testing.T) {
	repo := &checkoutOrderRepo{}
	uc := NewOrderUsecase(repo, nil, checkoutTx{})
	_, err := uc.CustomerOrder(context.Background(), model.NewID(), model.NewID())
	if err == nil {
		t.Fatal("expected an unknown customer order to be hidden")
	}
}
