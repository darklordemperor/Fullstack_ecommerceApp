package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestRefundReconciliationWorkerCompletesRefundAndOrder(t *testing.T) {
	request, orders := refundFixture()
	request.Status = model.RefundStatusApprovedPendingProvider
	request.ProviderRefundID = "re_provider_42"
	request.ProviderStatus = model.RefundProviderStatusPending
	refunds := newRefundRepositoryFake(request)
	gateway := &refundGatewayFake{getResult: &domain.RefundResult{
		Reference: request.ProviderRefundID, PaymentReference: request.PaymentReference,
		Status:       model.RefundProviderStatusSucceeded,
		AmountSatang: request.AmountSatang, Currency: request.Currency,
	}}
	refundUsecase := NewRefundUsecase(refunds, orders, nil).WithProvider(gateway)
	events := []string{}
	worker := NewRefundReconciliationWorker(
		refunds, gateway, refundUsecase, immediateTransaction{},
		"worker-a", time.Second, time.Minute,
	).WithObserver(func(result string) { events = append(events, result) })

	if !worker.processOne(context.Background()) {
		t.Fatal("expected one refund to be processed")
	}
	stored, _ := refunds.FindByID(context.Background(), request.ID)
	if stored.Status != model.RefundStatusCompleted || stored.CompletedAt == nil ||
		stored.ReconcileAttempts != 1 || stored.ReconcileLeaseUntil != nil {
		t.Fatalf("unexpected reconciled refund: %+v", stored)
	}
	if orders.orders[0].PaymentStatus != model.PaymentStatusRefunded {
		t.Fatalf("order was not refunded: %+v", orders.orders[0])
	}
	if len(events) != 2 || events[0] != "poll" || events[1] != "completed" {
		t.Fatalf("unexpected worker observations: %v", events)
	}
}

func TestRefundReconciliationWorkerReschedulesProviderFailure(t *testing.T) {
	request, orders := refundFixture()
	request.Status = model.RefundStatusApprovedPendingProvider
	request.ProviderRefundID = "re_provider_42"
	refunds := newRefundRepositoryFake(request)
	gateway := &refundGatewayFake{err: errors.New("provider unavailable")}
	worker := NewRefundReconciliationWorker(
		refunds, gateway, NewRefundUsecase(refunds, orders, nil).WithProvider(gateway),
		immediateTransaction{}, "worker-a", time.Second, time.Minute,
	)

	if !worker.processOne(context.Background()) {
		t.Fatal("expected one refund to be claimed")
	}
	stored, _ := refunds.FindByID(context.Background(), request.ID)
	if stored.Status != model.RefundStatusApprovedPendingProvider ||
		stored.NextReconcileAt == nil || stored.ReconcileLeaseUntil != nil ||
		stored.LastReconcileError == "" {
		t.Fatalf("failed lookup was not safely rescheduled: %+v", stored)
	}
}

func TestRequestProviderReconciliationDoesNotCreateRefund(t *testing.T) {
	request, orders := refundFixture()
	request.Status = model.RefundStatusApprovedPendingProvider
	request.ProviderRefundID = "re_provider_42"
	refunds := newRefundRepositoryFake(request)
	gateway := &refundGatewayFake{}
	usecase := NewRefundUsecase(refunds, orders, nil).WithProvider(gateway)

	if err := usecase.RequestProviderReconciliation(context.Background(), request.ID); err != nil {
		t.Fatalf("request reconciliation: %v", err)
	}
	stored, _ := refunds.FindByID(context.Background(), request.ID)
	if stored.NextReconcileAt == nil {
		t.Fatal("reconciliation was not queued")
	}
	if gateway.calls != 0 {
		t.Fatalf("admin recheck must not create a refund, got %d calls", gateway.calls)
	}
}

func TestRequestProviderReconciliationDoesNotStealActiveLease(t *testing.T) {
	request, orders := refundFixture()
	request.Status = model.RefundStatusApprovedPendingProvider
	request.ProviderRefundID = "re_provider_42"
	leaseUntil := time.Now().UTC().Add(time.Minute)
	request.ReconcileLeaseUntil = &leaseUntil
	request.ReconcileWorkerID = "worker-a"
	refunds := newRefundRepositoryFake(request)
	usecase := NewRefundUsecase(refunds, orders, nil)

	if err := usecase.RequestProviderReconciliation(context.Background(), request.ID); err != domain.ErrInvalidRefundStatus {
		t.Fatalf("expected active lease conflict, got %v", err)
	}
	stored, _ := refunds.FindByID(context.Background(), request.ID)
	if stored.ReconcileWorkerID != "worker-a" {
		t.Fatalf("active lease was stolen: %+v", stored)
	}
}

func TestRefundReconciliationDelayCaps(t *testing.T) {
	if got := refundReconciliationDelay(1, 15*time.Second); got != 15*time.Second {
		t.Fatalf("first retry delay = %s", got)
	}
	if got := refundReconciliationDelay(100, 15*time.Second); got != maxRefundReconciliationDelay {
		t.Fatalf("capped retry delay = %s", got)
	}
}

type immediateTransaction struct{}

func (immediateTransaction) WithinTransaction(
	ctx context.Context,
	fn func(context.Context) error,
) error {
	return fn(ctx)
}

func (t immediateTransaction) WithinTransactionThen(ctx context.Context, fn func(context.Context) error, applied func()) error {
	if err := t.WithinTransaction(ctx, fn); err != nil {
		return err
	}
	applied()
	return nil
}

func TestShopRefundIsSentAgainButNotAfterTheProviderForgot(t *testing.T) {
	_, orders := refundFixture()
	refunds := newRefundRepositoryFake()
	gateway := &refundGatewayFake{err: errors.New("provider unavailable")}
	refundUsecase := NewRefundUsecase(refunds, orders, nil).WithProvider(gateway)
	request, err := refundUsecase.createForShop(context.Background(), &orders.orders[0])
	if err != nil {
		t.Fatal(err)
	}
	stored := refunds.items[request.ID]
	stored.CreatedAt = time.Now()
	worker := NewRefundReconciliationWorker(
		refunds, gateway, refundUsecase, immediateTransaction{}, "worker-a", time.Second, time.Minute,
	)
	if !worker.processOne(context.Background()) || gateway.calls != 1 || stored.NextReconcileAt == nil {
		t.Fatalf("a failed submission must be tried later: %d calls, %+v", gateway.calls, stored)
	}

	gateway.err, stored.NextReconcileAt = nil, nil
	stored.CreatedAt = time.Now().Add(-refundSubmitWindow - time.Minute)
	if worker.processOne(context.Background()) || gateway.calls != 1 {
		t.Fatalf("an old refund was sent again: %d calls", gateway.calls)
	}
}
