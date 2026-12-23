package usecase

import (
	"context"
	"errors"
	"log/slog"
	"time"

	"ecommerce/backend/internal/domain"
)

// salesProjectionBatchSize bounds one sweep; a full batch sweeps again at once.
const salesProjectionBatchSize = 500

// errSalesCounted rolls back a batch another worker counted first.
var errSalesCounted = errors.New("sales already counted")

// SalesProjectionWorker adds paid checkouts to the products' sold_count,
// which sorts the catalog by popularity. Each product is written once per
// sweep however many customers bought it.
type SalesProjectionWorker struct {
	sales    domain.PaidSalesProjection
	tx       domain.TransactionManager
	interval time.Duration
	work     WorkObserver
}

func NewSalesProjectionWorker(
	sales domain.PaidSalesProjection,
	tx domain.TransactionManager,
	interval time.Duration,
	observer WorkObserver,
) *SalesProjectionWorker {
	if interval <= 0 {
		interval = 5 * time.Second
	}
	return &SalesProjectionWorker{sales: sales, tx: tx, interval: interval, work: observer}
}

// Project counts one batch and returns how many checkouts it held.
func (w *SalesProjectionWorker) Project(ctx context.Context) (int, error) {
	sales, err := w.sales.PendingPaidSales(ctx, salesProjectionBatchSize)
	if err != nil {
		return 0, err
	}
	w.work.Polled(WorkerSalesProjection)
	if len(sales.CheckoutIDs) == 0 {
		return 0, nil
	}
	itemCtx, done := w.work.Started(ctx, WorkerSalesProjection)
	err = w.tx.WithinTransaction(itemCtx, func(txCtx context.Context) error {
		applied, err := w.sales.ApplyPaidSales(txCtx, sales)
		if err == nil && !applied {
			return errSalesCounted
		}
		return err
	})
	if errors.Is(err, errSalesCounted) {
		done(nil)
		return 0, nil
	}
	done(err)
	if err != nil {
		return 0, err
	}
	return len(sales.CheckoutIDs), nil
}

// Run projects on the interval until ctx ends.
func (w *SalesProjectionWorker) Run(ctx context.Context) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		counted, err := w.Project(ctx)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, "sales projection sweep failed", "error", err)
		}
		delay := w.interval
		if counted == salesProjectionBatchSize {
			delay = 0
		}
		timer.Reset(delay)
	}
}
