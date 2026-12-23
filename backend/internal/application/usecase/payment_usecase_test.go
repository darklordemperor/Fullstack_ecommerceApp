package usecase

import (
	"context"
	"slices"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestMockPaymentRequiresExplicitConfirmationAndIsIdempotent(t *testing.T) {
	userID := model.NewID()
	orderID := model.NewID()
	checkoutID := model.NewID()
	receipts := &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{
		"checkout-test-key-0002": {
			ID: checkoutID, UserID: userID, Key: "checkout-test-key-0002",
			OrderIDs: []model.ID{orderID}, OrderCount: 1,
			TotalSatang: 19900, PaymentStatus: model.PaymentStatusPending,
		},
	}}
	orders := &checkoutOrderRepo{orders: []model.Order{{
		ID: orderID, Status: model.OrderStatusPendingPayment,
		PaymentStatus: model.PaymentStatusPending,
	}}}
	gateway := &fakePaymentGateway{mock: true}
	coupons := &couponFake{}
	productID := model.NewID()
	products := &checkoutProductRepo{products: map[model.ID]*model.Product{
		productID: {ID: productID, Stock: 0},
	}}
	reservations := &stockReservationFake{items: []model.StockReservation{{
		ID: model.NewID(), CheckoutID: checkoutID, UserID: userID,
		ProductID: productID, Quantity: 1,
		Status:    model.StockReservationReserved,
		ExpiresAt: time.Now().UTC().Add(15 * time.Minute),
	}}}
	inventory := NewStockReservationUsecase(
		reservations, products, receipts, orders, coupons, checkoutTx{}, 24*time.Hour,
	).WithInventoryMovements(&inventoryMovementFake{})
	uc := NewPaymentUsecase(
		gateway, receipts, orders, checkoutTx{},
	).WithCoupons(coupons).WithInventoryReconciliation(
		inventory, &paymentEventFake{}, 24*time.Hour,
	)

	session, err := uc.Prepare(context.Background(), userID, "checkout-test-key-0002")
	if err != nil {
		t.Fatalf("prepare payment: %v", err)
	}
	if !session.IsMock || session.Status != model.PaymentStatusPending ||
		session.Reference == "" || orders.orders[0].Status != model.OrderStatusPendingPayment {
		t.Fatalf("payment should remain pending before confirmation: session=%+v order=%+v", session, orders.orders[0])
	}
	if session.CheckoutID != checkoutID.Hex() ||
		len(session.OrderIDs) != 1 ||
		session.OrderIDs[0] != orderID.Hex() {
		t.Fatalf("payment session lost checkout order identity: %+v", session)
	}

	if err := uc.ConfirmMock(context.Background(), userID, session.Reference); err != nil {
		t.Fatalf("confirm mock payment: %v", err)
	}
	if err := uc.ConfirmMock(context.Background(), userID, session.Reference); err != nil {
		t.Fatalf("repeat confirmation must be safe: %v", err)
	}
	if orders.orders[0].PaymentStatus != model.PaymentStatusPaid ||
		orders.orders[0].Status != model.OrderStatusPaid {
		t.Fatalf("expected paid order, got %+v", orders.orders[0])
	}
	if coupons.redeemCalls != 1 || coupons.releaseCalls != 0 {
		t.Fatalf(
			"expected one coupon redemption, redeem=%d release=%d",
			coupons.redeemCalls,
			coupons.releaseCalls,
		)
	}
	if reservations.items[0].Status != model.StockReservationCommitted {
		t.Fatalf("reservation was not committed: %+v", reservations.items[0])
	}
}

func TestWebhookRejectsAmountMismatch(t *testing.T) {
	userID := model.NewID()
	receipts := &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{
		"checkout-test-key-0003": {
			ID: model.NewID(), UserID: userID, Key: "checkout-test-key-0003",
			TotalSatang: 10000, PaymentReference: "pi_test",
		},
	}}
	uc := NewPaymentUsecase(
		&fakePaymentGateway{event: paymentProviderEvent(
			"evt_test", "pi_test", model.PaymentStatusPaid, 9999,
		)},
		receipts, &checkoutOrderRepo{}, checkoutTx{},
	)
	results := []string{}
	uc.WithResultObserver(func(result string) { results = append(results, result) })
	if err := uc.HandleWebhook(context.Background(), []byte("{}"), "signature"); err != ErrPaymentMismatch {
		t.Fatalf("expected payment mismatch, got %v", err)
	}
	if !slices.Equal(results, []string{PaymentResultMismatch}) {
		t.Fatalf("reported results = %v", results)
	}
}

func TestFailedWebhookReleasesStockExactlyOnce(t *testing.T) {
	userID := model.NewID()
	checkoutID := model.NewID()
	orderID := model.NewID()
	productID := model.NewID()
	receipts := &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{
		"failed-webhook-checkout": {
			ID: checkoutID, UserID: userID, Key: "failed-webhook-checkout",
			OrderIDs: []model.ID{orderID}, TotalSatang: 10000,
			PaymentProvider: "stripe", PaymentReference: "pi_failed",
			PaymentStatus: model.PaymentStatusPending,
			ExpiresAt:     time.Now().UTC().Add(15 * time.Minute),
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
		ID: model.NewID(), CheckoutID: checkoutID, UserID: userID,
		ProductID: productID, Quantity: 1,
		Status:    model.StockReservationReserved,
		ExpiresAt: time.Now().UTC().Add(15 * time.Minute),
	}}}
	coupons := &couponFake{}
	movements := &inventoryMovementFake{}
	inventory := NewStockReservationUsecase(
		reservations, products, receipts, orders, coupons, checkoutTx{}, 24*time.Hour,
	).WithInventoryMovements(movements)
	events := &paymentEventFake{}
	gateway := &fakePaymentGateway{event: paymentProviderEvent(
		"evt_failed", "pi_failed", model.PaymentStatusFailed, 10000,
	)}
	uc := NewPaymentUsecase(gateway, receipts, orders, checkoutTx{}).
		WithCoupons(coupons).
		WithInventoryReconciliation(inventory, events, 24*time.Hour)
	results := []string{}
	uc.WithResultObserver(func(result string) { results = append(results, result) })

	for attempt := 0; attempt < 2; attempt++ {
		if err := uc.HandleWebhook(
			context.Background(), []byte("{}"), "signature",
		); err != nil {
			t.Fatalf("failed webhook attempt %d: %v", attempt+1, err)
		}
	}
	if !slices.Equal(results, []string{PaymentResultFailed}) {
		t.Fatalf("a repeated event must count once, got %v", results)
	}
	if products.products[productID].Stock != 1 {
		t.Fatalf("stock restored more than once or not at all: %d", products.products[productID].Stock)
	}
	if reservations.items[0].Status != model.StockReservationReleased ||
		reservations.items[0].Reason != "payment_failed" {
		t.Fatalf("reservation was not released: %+v", reservations.items[0])
	}
	if receipts.items["failed-webhook-checkout"].PaymentStatus != model.PaymentStatusFailed ||
		orders.orders[0].Status != model.OrderStatusCancelled {
		t.Fatalf("failed payment state was not reconciled: checkout=%+v order=%+v",
			receipts.items["failed-webhook-checkout"], orders.orders[0])
	}
	if coupons.releaseCalls != 1 || events.recorded != 1 {
		t.Fatalf("webhook was not idempotent: coupon releases=%d events=%d",
			coupons.releaseCalls, events.recorded)
	}
	if len(movements.items) != 1 ||
		movements.items[0].Type != model.InventoryMovementReleased ||
		movements.items[0].Delta != 1 {
		t.Fatalf("unexpected failed-payment ledger: %+v", movements.items)
	}
}

func TestPaidWebhookCommitsReservationExactlyOnce(t *testing.T) {
	userID := model.NewID()
	checkoutID := model.NewID()
	orderID := model.NewID()
	productID := model.NewID()
	receipts := &checkoutReceiptRepo{items: map[string]*model.CheckoutRequest{
		"paid-webhook-checkout": {
			ID: checkoutID, UserID: userID, Key: "paid-webhook-checkout",
			OrderIDs: []model.ID{orderID}, TotalSatang: 25900,
			PaymentProvider: "stripe", PaymentReference: "pi_paid",
			PaymentStatus: model.PaymentStatusPending,
			ExpiresAt:     time.Now().UTC().Add(15 * time.Minute),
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
		ID: model.NewID(), CheckoutID: checkoutID, UserID: userID,
		ProductID: productID, Quantity: 1,
		Status:    model.StockReservationReserved,
		ExpiresAt: time.Now().UTC().Add(15 * time.Minute),
	}}}
	coupons := &couponFake{}
	movements := &inventoryMovementFake{}
	inventory := NewStockReservationUsecase(
		reservations, products, receipts, orders, coupons, checkoutTx{}, 24*time.Hour,
	).WithInventoryMovements(movements)
	events := &paymentEventFake{}
	gateway := &fakePaymentGateway{event: paymentProviderEvent(
		"evt_paid", "pi_paid", model.PaymentStatusPaid, 25900,
	)}
	uc := NewPaymentUsecase(gateway, receipts, orders, checkoutTx{}).
		WithCoupons(coupons).
		WithInventoryReconciliation(inventory, events, 24*time.Hour)
	results := []string{}
	uc.WithResultObserver(func(result string) { results = append(results, result) })

	for attempt := 0; attempt < 2; attempt++ {
		if err := uc.HandleWebhook(
			context.Background(), []byte("{}"), "signature",
		); err != nil {
			t.Fatalf("paid webhook attempt %d: %v", attempt+1, err)
		}
	}
	if !slices.Equal(results, []string{PaymentResultPaid}) {
		t.Fatalf("a repeated event must count once, got %v", results)
	}
	if reservations.items[0].Status != model.StockReservationCommitted ||
		reservations.items[0].Reason != "payment_confirmed" {
		t.Fatalf("reservation was not committed: %+v", reservations.items[0])
	}
	if receipts.items["paid-webhook-checkout"].PaymentStatus != model.PaymentStatusPaid ||
		orders.orders[0].Status != model.OrderStatusPaid {
		t.Fatalf("paid state was not reconciled: checkout=%+v order=%+v",
			receipts.items["paid-webhook-checkout"], orders.orders[0])
	}
	if coupons.redeemCalls != 1 || events.recorded != 1 {
		t.Fatalf("paid webhook was not idempotent: coupon redemptions=%d events=%d",
			coupons.redeemCalls, events.recorded)
	}
	if len(movements.items) != 1 ||
		movements.items[0].Type != model.InventoryMovementCommitted ||
		movements.items[0].Delta != 0 {
		t.Fatalf("unexpected committed inventory ledger: %+v", movements.items)
	}
}

func TestRefundWebhookReconcilesExactlyOnce(t *testing.T) {
	refundEvent := domain.RefundEvent{
		RefundRequestID: model.NewID().Hex(), Reference: "re_test_42",
		PaymentReference: "pi_paid_42", Status: model.RefundProviderStatusSucceeded,
		AmountSatang: 19_900, Currency: "thb",
	}
	gateway := &fakePaymentGateway{event: &domain.ProviderWebhookEvent{
		ID: "evt_refund_42", Kind: domain.ProviderWebhookKindRefund, Refund: &refundEvent,
	}}
	events := &paymentEventFake{}
	reconciler := &refundReconcilerFake{}
	uc := NewPaymentUsecase(
		gateway, &checkoutReceiptRepo{}, &checkoutOrderRepo{}, checkoutTx{},
	).WithInventoryReconciliation(nil, events, 24*time.Hour).
		WithRefundReconciliation(reconciler)

	for attempt := 0; attempt < 2; attempt++ {
		if err := uc.HandleWebhook(context.Background(), []byte("{}"), "signature"); err != nil {
			t.Fatalf("refund webhook attempt %d: %v", attempt+1, err)
		}
	}
	if reconciler.calls != 1 || reconciler.event.Reference != refundEvent.Reference {
		t.Fatalf("refund event was not reconciled exactly once: %+v", reconciler)
	}
	if events.recorded != 1 {
		t.Fatalf("refund receipt was not idempotent: %d", events.recorded)
	}
}

type paymentEventFake struct {
	seen     map[string]bool
	recorded int
}

func (f *paymentEventFake) Record(
	_ context.Context,
	event model.PaymentWebhookEvent,
) (bool, error) {
	if f.seen == nil {
		f.seen = map[string]bool{}
	}
	if f.seen[event.ID] {
		return false, nil
	}
	f.seen[event.ID] = true
	f.recorded++
	return true, nil
}

type fakePaymentGateway struct {
	mock      bool
	event     *domain.ProviderWebhookEvent
	cancelErr error
	payment   *domain.PaymentEvent
	cancelled []string
	created   int
}

func (g *fakePaymentGateway) CancelIntent(_ context.Context, reference string) error {
	if g.cancelErr != nil {
		return g.cancelErr
	}
	g.cancelled = append(g.cancelled, reference)
	return nil
}

func (g *fakePaymentGateway) FindPayment(context.Context, string) (*domain.PaymentEvent, error) {
	return g.payment, nil
}

func (g *fakePaymentGateway) Provider() string       { return "mock" }
func (g *fakePaymentGateway) PublishableKey() string { return "" }
func (g *fakePaymentGateway) IsMock() bool           { return g.mock }
func (g *fakePaymentGateway) CreateIntent(
	_ context.Context, _ int64, checkoutID, _ string,
) (*domain.PaymentIntent, error) {
	g.created++
	return &domain.PaymentIntent{
		Reference: "mock_pi_" + checkoutID, ClientSecret: "mock_secret", Status: "requires_confirmation",
	}, nil
}
func (g *fakePaymentGateway) ParseWebhook([]byte, string) (*domain.ProviderWebhookEvent, error) {
	return g.event, nil
}

func paymentProviderEvent(
	id, reference, status string,
	amountSatang int64,
) *domain.ProviderWebhookEvent {
	return &domain.ProviderWebhookEvent{
		ID:   id,
		Kind: domain.ProviderWebhookKindPayment,
		Payment: &domain.PaymentEvent{
			Reference: reference, Status: status,
			AmountSatang: amountSatang, Currency: "thb",
		},
	}
}

type refundReconcilerFake struct {
	calls int
	event domain.RefundEvent
}

func (f *refundReconcilerFake) ReconcileProviderRefund(
	_ context.Context,
	event domain.RefundEvent,
) error {
	f.calls++
	f.event = event
	return nil
}
