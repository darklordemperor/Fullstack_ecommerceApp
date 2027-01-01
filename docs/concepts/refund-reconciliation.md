# What if the refund confirmation never arrives?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Fulfillment and accounting

Approving a refund can start external work without finishing it.

```mermaid
flowchart TD
    A["Lease a request"] --> B["Ask provider"]
    B --> C["Reconcile or reschedule"]
    B -->|Lookup failed| D["Back off and retry"]
```

## Follow the implementation

A worker claims pending checks using a lease, a time-limited right to handle a request. Defaults are a 15-second interval and a 60-second lease.

[refund_reconciliation_worker.go · L87–98](../../backend/internal/application/usecase/refund_reconciliation_worker.go#L87-L98)

```go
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
```

## Outcome and limits

The worker retrieves the existing provider refund. A missing or failed lookup schedules another check with a delay capped at 15 minutes. Do not initiate another payment reversal based on a timeout.

A refund of an order cancelled by its shop is also sent by this worker (`submitOne`). Repeating that is safe only while the provider remembers the idempotency key, so it stops after 20 hours.

[refund_reconciliation_worker.go · L131–140](../../backend/internal/application/usecase/refund_reconciliation_worker.go#L131-L140)

```go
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
```

## Check it

Find ReconcileProviderRefund below the lookup. Compare error and success paths in refund_reconciliation_worker_test.go.

[Read the local tests](../../backend/internal/application/usecase/refund_reconciliation_worker_test.go) for the scope of the assertions.

Related · [Why might Stripe receive no request during an outage?](circuit-breaker.md)

---

Previous · [Can a shop put the same return back twice?](restocking.md)

Next · [When does a sale become withdrawable?](seller-ledger.md)
