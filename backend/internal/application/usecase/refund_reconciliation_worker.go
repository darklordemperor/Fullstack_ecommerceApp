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

// refundSubmitWindow is how long a shop's refund is sent again after failures.
// Providers forget idempotency keys after a day, and a repeated call would
// then be a second refund; later ones wait for an administrator.
const refundSubmitWindow = 20 * time.Hour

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
	work     WorkObserver
}

// WithWorkObserver reports each reconciled refund to metrics and traces.
func (w *RefundReconciliationWorker) WithWorkObserver(observer WorkObserver) *RefundReconciliationWorker {
	w.work = observer
	return w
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
		workerID: workerID, interval: interval, lease: lease, work: unobserved{},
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
	if w.submitOne(ctx, now) {
		return true
	}
	request, err := w.refunds.ClaimProviderReconciliation(
		ctx, w.workerID, now, w.lease,
	)
	if err != nil {
		w.record("failed")
		slog.ErrorContext(ctx, "claim refund reconciliation", "error", err)
		return false
	}
	w.work.Polled(WorkerRefundReconcile)
	if request == nil {
		return false
	}
	itemCtx, done := w.work.Started(ctx, WorkerRefundReconcile)
	done(w.reconcile(itemCtx, request))
	return true
}

// submitOne sends one refund of an order cancelled by its shop to the provider.
func (w *RefundReconciliationWorker) submitOne(ctx context.Context, now time.Time) bool {
	request, err := w.refunds.ClaimSubmission(ctx, w.workerID, now, now.Add(-refundSubmitWindow), w.lease)
	if err != nil {
		w.record("failed")
		slog.ErrorContext(ctx, "claim refund submission", "error", err)
		return false
	}
	if request == nil {
		return false
	}
	itemCtx, done := w.work.Started(ctx, WorkerRefundReconcile)
	if err = w.usecase.submit(itemCtx, request); err != nil {
		w.reschedule(itemCtx, request, err)
	} else {
		// Ends the lease, so that the provider is asked for the result.
		err = w.refunds.ScheduleProviderReconciliation(itemCtx, request.ID, w.workerID, now, "")
	}
	done(err)
	return true
}

// reconcile applies the provider's state of one claimed refund, or schedules
// the next attempt and returns why.
func (w *RefundReconciliationWorker) reconcile(ctx context.Context, request *model.RefundRequest) error {
	result, err := w.gateway.GetRefund(ctx, request.ProviderRefundID)
	if err != nil {
		err = fmt.Errorf("retrieve provider refund: %w", err)
		w.reschedule(ctx, request, err)
		return err
	}
	if result == nil {
		w.reschedule(ctx, request, domain.ErrRefundProviderMismatch)
		return domain.ErrRefundProviderMismatch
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
		return err
	}

	switch result.Status {
	case model.RefundProviderStatusPending, model.RefundProviderStatusRequiresAction:
		retryAt := time.Now().UTC().Add(refundReconciliationDelay(request.ReconcileAttempts, w.interval))
		if err := w.refunds.ScheduleProviderReconciliation(
			ctx, request.ID, w.workerID, retryAt, "",
		); err != nil {
			w.record("failed")
			slog.ErrorContext(ctx, "schedule pending refund reconciliation", "refund_id", request.ID.Hex(), "error", err)
			return err
		}
		w.record("pending")
	default:
		w.record("completed")
	}
	return nil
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
