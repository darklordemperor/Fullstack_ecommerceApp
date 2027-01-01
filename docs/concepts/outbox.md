# How does a product change reach many shoppers?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Messaging and delivery

Sending to every interested customer would slow a shop update.

```mermaid
flowchart TD
    A["Save product and event"] --> B["Worker delivers"]
    B --> C["Mark complete"]
    B -->|Incomplete delivery| D["Retry with dedupe keys"]
```

## Follow the implementation

A qualifying price change queues durable work alongside the product write. The outbox is the stored list of work still to deliver.

[product_update_file.go · L139–150](../../backend/internal/application/usecase/product_update_file.go#L139-L150)

```go
for _, product := range changed {
	updated, err := u.products.Update(ctx, product.after.ID, sellerID, product.after)
	if err != nil {
		return err
	}
	if !updated {
		return domain.ErrProductNotOwned
	}
	if err := enqueuePriceDrop(ctx, u.outbox, &product.before, product.after); err != nil {
		return err
	}
}
```

## Outcome and limits

The worker claims an event for two minutes and completes it after delivery. Failure between those steps can repeat processing. Per-recipient deduplication keys limit duplicate inbox records.

[notification_fanout.go · L142–153](../../backend/internal/application/usecase/notification_fanout.go#L142-L153)

```go
func (w *NotificationFanoutWorker) handle(ctx context.Context, event *model.NotificationOutboxEvent) {
	ctx, done := w.work.Started(ctx, WorkerNotificationFanout)
	err := w.deliver(ctx, event)
	defer func() { done(err) }()
	if err != nil {
		w.recordFailure(ctx, event, err)
		return
	}
	if err = w.outbox.Complete(ctx, event.ID, w.workerID); err != nil {
		slog.ErrorContext(ctx, "notification fanout completion failed",
			"event_key", event.EventKey, "error", err)
		return
```

## Check it

Follow enqueuePriceDrop inside the update transaction and compare deliver with Complete. Inspect DedupeKey later in the worker.

[Integration evidence · wishlist_deal_integration_test.go](../../backend/internal/app/wishlist_deal_integration_test.go)

Related · [Can yesterday's spreadsheet undo today's sales?](inventory-file.md)

---

Previous · [Why does a sixth chat window stop updating?](stream-limits.md)

Next · [What happens when a notification keeps failing?](dead-letters.md)
