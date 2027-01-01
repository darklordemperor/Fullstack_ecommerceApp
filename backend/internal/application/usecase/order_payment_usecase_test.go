package usecase

import (
	"context"
	"errors"
	"fmt"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// unpaidCheckout is one pending checkout that created an order for each of
// two sellers, with one reserved unit per order.
type unpaidCheckout struct {
	userID       model.ID
	checkoutID   model.ID
	orderIDs     []model.ID
	productID    model.ID
	receipts     *checkoutReceiptRepo
	orders       *checkoutOrderRepo
	products     *checkoutProductRepo
	reservations *stockReservationFake
	coupons      *couponFake
	gateway      *fakePaymentGateway
	inventory    *StockReservationUsecase
	payments     *PaymentUsecase
}

func newUnpaidCheckout(t *testing.T, expiresAt time.Time) *unpaidCheckout {
	t.Helper()
	f := &unpaidCheckout{
		userID:     model.NewID(),
		checkoutID: model.NewID(),
		orderIDs:   []model.ID{model.NewID(), model.NewID()},
		productID:  model.NewID(),
		coupons:    &couponFake{},
		gateway:    &fakePaymentGateway{mock: true},
	}
	f.receipts = &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{
		"unpaid-checkout-key": {
			ID: f.checkoutID, UserID: f.userID, Key: "unpaid-checkout-key",
			OrderIDs: f.orderIDs, OrderCount: 2, TotalSatang: 39800,
			PaymentStatus: model.PaymentStatusPending, ExpiresAt: expiresAt,
		},
	}}
	f.orders = &checkoutOrderRepo{}
	for _, id := range f.orderIDs {
		f.orders.orders = append(f.orders.orders, model.Order{
			ID: id, CustomerID: f.userID, Status: model.OrderStatusPendingPayment,
			PaymentStatus: model.PaymentStatusPending,
		})
	}
	f.products = &checkoutProductRepo{products: map[model.ID]*model.Product{
		f.productID: {ID: f.productID, Stock: 3},
	}}
	f.reservations = &stockReservationFake{}
	for range f.orderIDs {
		f.reservations.items = append(f.reservations.items, model.StockReservation{
			ID: model.NewID(), CheckoutID: f.checkoutID, UserID: f.userID,
			ProductID: f.productID, Quantity: 1,
			Status: model.StockReservationReserved, ExpiresAt: expiresAt,
		})
	}
	f.inventory = NewStockReservationUsecase(
		f.reservations, f.products, f.receipts, f.orders, f.coupons, checkoutTx{}, 24*time.Hour,
	).WithInventoryMovements(&inventoryMovementFake{})
	f.payments = NewPaymentUsecase(f.gateway, f.receipts, f.orders, checkoutTx{}).
		WithCoupons(f.coupons).
		WithInventoryReconciliation(f.inventory, &paymentEventFake{}, 24*time.Hour).
		WithOrderCheckouts(f.receipts)
	return f
}

func (f *unpaidCheckout) checkout() *model.CheckoutRequest {
	return f.receipts.items["unpaid-checkout-key"]
}

func TestCancelOrderCancelsTheWholeCheckoutAndReleasesStock(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(15*time.Minute))
	ctx := context.Background()
	session, err := f.payments.PrepareOrder(ctx, f.userID, f.orderIDs[1])
	if err != nil {
		t.Fatalf("prepare order payment: %v", err)
	}

	cancelled, err := f.payments.CancelOrder(ctx, f.userID, f.orderIDs[1], model.CancelReasonFoundCheaper)
	if err != nil {
		t.Fatalf("cancel order: %v", err)
	}
	if len(cancelled) != 2 || cancelled[0] != f.orderIDs[0] || cancelled[1] != f.orderIDs[1] {
		t.Fatalf("cancel should report every order of the checkout, got %v", cancelled)
	}
	if len(f.gateway.cancelled) != 1 || f.gateway.cancelled[0] != session.Reference {
		t.Fatalf("provider intent should be cancelled once, got %v", f.gateway.cancelled)
	}
	if f.checkout().PaymentStatus != model.PaymentStatusFailed {
		t.Fatalf("checkout should be failed, got %q", f.checkout().PaymentStatus)
	}
	for _, order := range f.orders.orders {
		if order.Status != model.OrderStatusCancelled ||
			order.PaymentStatus != model.PaymentStatusFailed ||
			order.CancelReason != model.CancelReasonFoundCheaper {
			t.Fatalf("order should be cancelled: %+v", order)
		}
	}
	for _, reservation := range f.reservations.items {
		if reservation.Status != model.StockReservationReleased ||
			reservation.Reason != "customer_cancelled" {
			t.Fatalf("reservation should be released by the customer: %+v", reservation)
		}
	}
	if stock := f.products.products[f.productID].Stock; stock != 5 {
		t.Fatalf("both reserved units should be restored, stock=%d", stock)
	}
	if f.coupons.releaseCalls != 1 {
		t.Fatalf("checkout coupons should be released once, got %d", f.coupons.releaseCalls)
	}

	again, err := f.payments.CancelOrder(ctx, f.userID, f.orderIDs[0], "")
	if err != nil || len(again) != 2 {
		t.Fatalf("repeating the cancel should succeed: ids=%v err=%v", again, err)
	}
	if len(f.gateway.cancelled) != 1 || f.products.products[f.productID].Stock != 5 {
		t.Fatalf("repeated cancel must not touch the provider or stock again")
	}
}

func TestCancelOrderRefusesAnUnknownReason(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(15*time.Minute))
	// Reasons the system sets are not the customer's to give.
	for _, reason := range []string{"bored", model.CancelReasonExpired, model.CancelReasonNotGiven} {
		_, err := f.payments.CancelOrder(context.Background(), f.userID, f.orderIDs[0], reason)
		if !errors.Is(err, domain.ErrInvalidCancelReason) {
			t.Fatalf("reason %q: got %v", reason, err)
		}
	}
	if f.checkout().PaymentStatus != model.PaymentStatusPending {
		t.Fatal("a refused reason must not cancel the order")
	}
}

func TestCancelOrderWithoutPaymentIntent(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(15*time.Minute))
	if _, err := f.payments.CancelOrder(context.Background(), f.userID, f.orderIDs[0], ""); err != nil {
		t.Fatalf("cancel order: %v", err)
	}
	if len(f.gateway.cancelled) != 0 {
		t.Fatalf("a checkout without an intent has nothing to cancel at the provider")
	}
	if f.checkout().PaymentStatus != model.PaymentStatusFailed {
		t.Fatalf("checkout should be failed, got %q", f.checkout().PaymentStatus)
	}
}

func TestCancelOrderRefusesAPaymentInProgress(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(15*time.Minute))
	ctx := context.Background()
	if _, err := f.payments.PrepareOrder(ctx, f.userID, f.orderIDs[0]); err != nil {
		t.Fatalf("prepare order payment: %v", err)
	}
	f.gateway.cancelErr = domain.ErrPaymentInProgress

	_, err := f.payments.CancelOrder(ctx, f.userID, f.orderIDs[0], "")
	if !errors.Is(err, domain.ErrPaymentInProgress) {
		t.Fatalf("expected ErrPaymentInProgress, got %v", err)
	}
	if f.checkout().PaymentStatus != model.PaymentStatusPending ||
		f.products.products[f.productID].Stock != 3 {
		t.Fatalf("a refused cancel must leave the checkout and stock untouched")
	}
}

func TestCancelOrderRefusesAPaidOrder(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(15*time.Minute))
	f.checkout().PaymentStatus = model.PaymentStatusPaid

	_, err := f.payments.CancelOrder(context.Background(), f.userID, f.orderIDs[0], "")
	if !errors.Is(err, domain.ErrOrderNotPending) {
		t.Fatalf("expected ErrOrderNotPending, got %v", err)
	}
	if len(f.gateway.cancelled) != 0 {
		t.Fatalf("a paid checkout must not reach the provider")
	}
}

func TestCancelOrderOfAnotherCustomer(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(15*time.Minute))
	_, err := f.payments.CancelOrder(context.Background(), model.NewID(), f.orderIDs[0], "")
	if !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("expected ErrNotFound, got %v", err)
	}
	if f.checkout().PaymentStatus != model.PaymentStatusPending {
		t.Fatalf("another customer's checkout must stay pending")
	}
}

func TestPrepareOrderReusesTheCheckoutPaymentSession(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(15*time.Minute))
	ctx := context.Background()
	first, err := f.payments.PrepareOrder(ctx, f.userID, f.orderIDs[0])
	if err != nil {
		t.Fatalf("prepare order payment: %v", err)
	}
	second, err := f.payments.PrepareOrder(ctx, f.userID, f.orderIDs[1])
	if err != nil {
		t.Fatalf("prepare again: %v", err)
	}
	if first.Reference != second.Reference || f.gateway.created != 1 {
		t.Fatalf("pay again should reuse one intent: %q vs %q, created=%d",
			first.Reference, second.Reference, f.gateway.created)
	}
	if first.CheckoutID != f.checkoutID.Hex() || len(first.OrderIDs) != 2 {
		t.Fatalf("session lost checkout identity: %+v", first)
	}
	if err := f.payments.ConfirmMock(ctx, f.userID, second.Reference); err != nil {
		t.Fatalf("confirm mock payment: %v", err)
	}
	for _, order := range f.orders.orders {
		if order.Status != model.OrderStatusPaid {
			t.Fatalf("paying again should pay every order: %+v", order)
		}
	}

	_, err = f.payments.PrepareOrder(ctx, f.userID, f.orderIDs[0])
	if !errors.Is(err, domain.ErrOrderNotPending) {
		t.Fatalf("a paid order cannot be paid again, got %v", err)
	}
}

func TestPrepareOrderAfterTheReservationExpired(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(-time.Minute))
	_, err := f.payments.PrepareOrder(context.Background(), f.userID, f.orderIDs[0])
	if !errors.Is(err, domain.ErrStockReservationExpired) {
		t.Fatalf("expected ErrStockReservationExpired, got %v", err)
	}
	if f.checkout().PaymentStatus != model.PaymentStatusFailed ||
		f.orders.orders[0].Status != model.OrderStatusCancelled ||
		f.reservations.items[0].Reason != "checkout_expired" {
		t.Fatalf("an expired checkout should be cancelled as expired")
	}
	if f.gateway.created != 0 {
		t.Fatalf("an expired checkout must not create a payment intent")
	}
}

func TestExpiryCancelsThePaymentIntentBeforeReleasingStock(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(-time.Minute))
	f.inventory.WithPaymentCancellation(f.gateway)
	f.checkout().PaymentReference = "pi_expired"

	processed, err := f.inventory.ExpireDue(context.Background(), time.Now().UTC(), 10)
	if err != nil || processed != 1 {
		t.Fatalf("expire due: processed=%d err=%v", processed, err)
	}
	if len(f.gateway.cancelled) != 1 || f.gateway.cancelled[0] != "pi_expired" {
		t.Fatalf("expiry should cancel the provider intent, got %v", f.gateway.cancelled)
	}
	if f.checkout().PaymentStatus != model.PaymentStatusFailed ||
		f.products.products[f.productID].Stock != 5 ||
		f.reservations.items[0].Reason != "checkout_expired" ||
		f.orders.orders[0].CancelReason != model.CancelReasonExpired {
		t.Fatalf("expiry should cancel the checkout and restore stock")
	}
}

func TestExpiryWithoutPaymentIntentSkipsTheProvider(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(-time.Minute))
	f.inventory.WithPaymentCancellation(f.gateway)

	expired, err := f.inventory.ExpireCheckout(context.Background(), f.checkoutID, time.Now().UTC())
	if err != nil || !expired {
		t.Fatalf("expire checkout: expired=%v err=%v", expired, err)
	}
	if len(f.gateway.cancelled) != 0 {
		t.Fatalf("a checkout without an intent has nothing to cancel at the provider")
	}
}

func TestExpiryWaitsForAPaymentInProgress(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(-time.Minute))
	f.inventory.WithPaymentCancellation(f.gateway)
	f.checkout().PaymentReference = "pi_processing"
	f.gateway.cancelErr = domain.ErrPaymentInProgress
	ctx := context.Background()

	processed, err := f.inventory.ExpireDue(ctx, time.Now().UTC(), 10)
	if err != nil || processed != 0 {
		t.Fatalf("a processing payment must defer expiry: processed=%d err=%v", processed, err)
	}
	if f.checkout().PaymentStatus != model.PaymentStatusPending ||
		f.products.products[f.productID].Stock != 3 ||
		f.reservations.items[0].Status != model.StockReservationReserved {
		t.Fatalf("a deferred expiry must keep the checkout and its stock reserved")
	}
	if _, err := f.payments.PrepareOrder(ctx, f.userID, f.orderIDs[0]); !errors.Is(err, domain.ErrPaymentInProgress) {
		t.Fatalf("pay-again during a processing payment should say so, got %v", err)
	}

	f.gateway.event = paymentProviderEvent("evt_late_success", "pi_processing", model.PaymentStatusPaid, 39800)
	if err := f.payments.HandleWebhook(ctx, nil, ""); err != nil {
		t.Fatalf("late payment webhook: %v", err)
	}
	if f.checkout().PaymentStatus != model.PaymentStatusPaid ||
		f.orders.orders[0].Status != model.OrderStatusPaid ||
		f.reservations.items[0].Status != model.StockReservationCommitted {
		t.Fatalf("the provider's success should still pay the order")
	}
}

// The provider has the money but its webhook never came: whoever looks next
// settles the order, and the late webhook changes nothing.
func TestAPaymentWithoutItsWebhookIsRecovered(t *testing.T) {
	ctx := context.Background()
	paid := &domain.PaymentEvent{
		Reference: "pi_lost_webhook", Status: model.PaymentStatusPaid, AmountSatang: 39800, Currency: "thb",
	}
	for name, look := range map[string]func(*unpaidCheckout) error{
		"expiry": func(f *unpaidCheckout) error {
			_, err := f.inventory.ExpireDue(ctx, time.Now().UTC(), 10)
			return err
		},
		"pay again": func(f *unpaidCheckout) error {
			_, err := f.payments.PrepareOrder(ctx, f.userID, f.orderIDs[0])
			return expectError(err, domain.ErrOrderNotPending)
		},
		"cancel": func(f *unpaidCheckout) error {
			_, err := f.payments.CancelOrder(ctx, f.userID, f.orderIDs[0], "")
			return expectError(err, domain.ErrOrderNotPending)
		},
		"checkout retry": func(f *unpaidCheckout) error {
			session, err := f.payments.Prepare(ctx, f.userID, "unpaid-checkout-key")
			if err == nil && session.Status != model.PaymentStatusPaid {
				return errors.New("retry should report the payment, got " + session.Status)
			}
			return err
		},
	} {
		t.Run(name, func(t *testing.T) {
			f := newUnpaidCheckout(t, time.Now().UTC().Add(-time.Minute))
			var results []string
			f.payments.WithResultObserver(func(result string) { results = append(results, result) })
			f.inventory.WithPaymentCancellation(f.gateway)
			f.checkout().PaymentReference = "pi_lost_webhook"
			f.gateway.cancelErr, f.gateway.payment = domain.ErrPaymentInProgress, paid

			if err := look(f); err != nil {
				t.Fatal(err)
			}
			f.gateway.event = paymentProviderEvent("evt_late", "pi_lost_webhook", model.PaymentStatusPaid, 39800)
			if err := f.payments.HandleWebhook(ctx, nil, ""); err != nil {
				t.Fatalf("late webhook: %v", err)
			}
			if f.checkout().PaymentStatus != model.PaymentStatusPaid ||
				f.orders.orders[0].Status != model.OrderStatusPaid ||
				f.reservations.items[0].Status != model.StockReservationCommitted {
				t.Fatalf("the order should be paid: %+v", f.checkout())
			}
			if len(results) != 1 || results[0] != PaymentResultRecovered {
				t.Fatalf("results = %v, want one recovery", results)
			}
		})
	}
}

func TestARecoveredPaymentMustMatchItsCheckout(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(-time.Minute))
	f.inventory.WithPaymentCancellation(f.gateway)
	f.checkout().PaymentReference = "pi_short"
	f.gateway.cancelErr = domain.ErrPaymentInProgress
	f.gateway.payment = &domain.PaymentEvent{
		Reference: "pi_short", Status: model.PaymentStatusPaid, AmountSatang: 100, Currency: "thb",
	}
	if _, err := f.inventory.ExpireDue(context.Background(), time.Now().UTC(), 10); !errors.Is(err, ErrPaymentMismatch) {
		t.Fatalf("error = %v, want a mismatch", err)
	}
	if f.checkout().PaymentStatus != model.PaymentStatusPending {
		t.Fatal("a wrong amount must not pay or cancel the order")
	}
}

func expectError(got, want error) error {
	if errors.Is(got, want) {
		return nil
	}
	return fmt.Errorf("error = %w, want %w", got, want)
}

func TestExpiryRetriesAfterAProviderError(t *testing.T) {
	f := newUnpaidCheckout(t, time.Now().UTC().Add(-time.Minute))
	f.inventory.WithPaymentCancellation(f.gateway)
	f.checkout().PaymentReference = "pi_unreachable"
	f.gateway.cancelErr = errors.New("provider unavailable")
	ctx := context.Background()

	if _, err := f.inventory.ExpireDue(ctx, time.Now().UTC(), 10); err == nil {
		t.Fatal("a provider error should be reported to the worker")
	}
	if f.checkout().PaymentStatus != model.PaymentStatusPending {
		t.Fatalf("stock must not be released while the intent may still be paid")
	}

	f.gateway.cancelErr = nil
	processed, err := f.inventory.ExpireDue(ctx, time.Now().UTC(), 10)
	if err != nil || processed != 1 {
		t.Fatalf("the next sweep should expire it: processed=%d err=%v", processed, err)
	}
}
