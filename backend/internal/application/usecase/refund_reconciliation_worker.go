package usecase

import (
	"context"
	"fmt"
	"log/slog"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

const maxRefundReconciliationDelay = 15 * time.Minute

// RefundReconciliationWorker recovers provider refund state when a webhook is
// delayed or lost. MongoDB owns the lease, so multiple API replicas can run the
// worker without polling or finalizing the same request concurrently.
type RefundReconciliationWorker struct {
	refunds  domain.RefundRepository
	gateway  domain.RefundGateway
	usecase  *RefundUsecase
	tx       domain.TransactionManager
	workerID string
	interval time.Duration
	lease    time.Duration
	observe  func(string)
}

func NewRefundReconciliationWorker(
	refunds domain.RefundRepository,
	gateway domain.RefundGateway,
	refundUsecase *RefundUsecase,
	tx domain.TransactionManager,
	workerID string,
	interval, lease time.Duration,
) *RefundReconciliationWorker {
	if interval <= 0 {
		interval = 15 * time.Second
	}
	if lease <= 0 {
		lease = time.Minute
	}
	return &RefundReconciliationWorker{
		refunds: refunds, gateway: gateway, usecase: refundUsecase, tx: tx,
		workerID: workerID, interval: interval, lease: lease,
	}
}

func (w *RefundReconciliationWorker) WithObserver(observer func(string)) *RefundReconciliationWorker {
	w.observe = observer
	return w
}

func (w *RefundReconciliationWorker) Run(ctx context.Context) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
			processed := w.processOne(ctx)
			delay := w.interval
			if processed {
				delay = 0
			}
			timer.Reset(delay)
		}
	}
}

func (w *RefundReconciliationWorker) processOne(ctx context.Context) bool {
	w.record("poll")
	now := time.Now().UTC()
	request, err := w.refunds.ClaimProviderReconciliation(
		ctx, w.workerID, now, w.lease,
	)
	if err != nil {
		w.record("failed")
		slog.ErrorContext(ctx, "claim refund reconciliation", "error", err)
		return false
	}
	if request == nil {
		return false
	}

	result, err := w.gateway.GetRefund(ctx, request.ProviderRefundID)
	if err != nil {
		w.reschedule(ctx, request, fmt.Errorf("retrieve provider refund: %w", err))
		return true
	}
	if result == nil {
		w.reschedule(ctx, request, domain.ErrRefundProviderMismatch)
		return true
	}

	event := domain.RefundEvent{
		RefundRequestID: request.ID.Hex(),
		Reference:       result.Reference, PaymentReference: result.PaymentReference,
		Status: result.Status, AmountSatang: result.AmountSatang,
		Currency: result.Currency, FailureReason: result.FailureReason,
	}
	err = w.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		return w.usecase.ReconcileProviderRefund(txCtx, event)
	})
	if err != nil {
		w.reschedule(ctx, request, err)
		return true
	}

	switch result.Status {
	case model.RefundProviderStatusPending, model.RefundProviderStatusRequiresAction:
		retryAt := time.Now().UTC().Add(refundReconciliationDelay(request.ReconcileAttempts, w.interval))
		if err := w.refunds.ScheduleProviderReconciliation(
			ctx, request.ID, w.workerID, retryAt, "",
		); err != nil {
			w.record("failed")
			slog.ErrorContext(ctx, "schedule pending refund reconciliation", "refund_id", request.ID.Hex(), "error", err)
			return true
		}
		w.record("pending")
	default:
		w.record("completed")
	}
	return true
}

func (w *RefundReconciliationWorker) reschedule(
	ctx context.Context,
	request *model.RefundRequest,
	cause error,
) {
	retryAt := time.Now().UTC().Add(refundReconciliationDelay(request.ReconcileAttempts, w.interval))
	if err := w.refunds.ScheduleProviderReconciliation(
		ctx, request.ID, w.workerID, retryAt, cause.Error(),
	); err != nil {
		slog.ErrorContext(ctx, "schedule failed refund reconciliation", "refund_id", request.ID.Hex(), "error", err)
	}
	w.record("failed")
	slog.WarnContext(ctx,
		"refund reconciliation deferred",
		"refund_id", request.ID.Hex(),
		"attempt", request.ReconcileAttempts,
		"retry_at", retryAt,
		"error", cause,
	)
}

func (w *RefundReconciliationWorker) record(result string) {
	if w.observe != nil {
		w.observe(result)
	}
}

func refundReconciliationDelay(attempt int, base time.Duration) time.Duration {
	if base <= 0 {
		base = 15 * time.Second
	}
	if attempt < 1 {
		attempt = 1
	}
	delay := base
	for i := 1; i < attempt && delay < maxRefundReconciliationDelay; i++ {
		if delay > maxRefundReconciliationDelay/2 {
			return maxRefundReconciliationDelay
		}
		delay *= 2
	}
	if delay > maxRefundReconciliationDelay {
		return maxRefundReconciliationDelay
	}
	return delay
}
