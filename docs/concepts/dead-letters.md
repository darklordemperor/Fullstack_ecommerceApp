# What happens when a notification keeps failing?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Messaging and delivery

A temporary delivery error should not consume every worker cycle.

```mermaid
flowchart TD
    A["Failed fanout"] --> B["Back off"]
    B --> C["Retry or dead letter"]
    B -->|Ten attempts| D["Isolate for review"]
```

## Follow the implementation

The worker delays attempts exponentially up to 300 seconds. At ten attempts it tries to move the event aside for investigation.

[notification_fanout.go · L175–186](../../backend/internal/application/usecase/notification_fanout.go#L175-L186)

```go
if event.Attempts >= notificationOutboxMaxAttempts {
	w.observe("dead")
	slog.ErrorContext(ctx, "notification fanout event dead-lettered",
		"event_key", event.EventKey,
		"seller_id", event.SellerID.Hex(),
		"attempt", event.Attempts,
		"error", cause)
	if err := w.outbox.DeadLetter(ctx, event.ID, w.workerID, cause.Error()); err != nil {
		slog.ErrorContext(ctx, "notification fanout dead-lettering failed",
			"event_key", event.EventKey, "error", err)
	}
	return
```

## Outcome and limits

Even marking the event dead can fail. Compare the EcommerceNotificationFanoutDeadLetter alert with stored state before planning recovery. Replaying a live event is outside this check.

[notification_fanout.go · L188–195](../../backend/internal/application/usecase/notification_fanout.go#L188-L195)

```go
w.observe("failed")
retrySeconds := math.Min(math.Pow(2, float64(event.Attempts)), 300)
retryAt := time.Now().UTC().Add(time.Duration(retrySeconds) * time.Second)
slog.WarnContext(ctx, "notification fanout delivery failed",
	"event_key", event.EventKey,
	"seller_id", event.SellerID.Hex(),
	"attempt", event.Attempts,
	"retry_at", retryAt,
```

## Check it

Find the attempt constant above recordFailure. Compare attempts nine and ten and confirm only the first computes another retry time.

[Read the local tests](../../backend/internal/application/usecase/notification_fanout_test.go) for the scope of the assertions.

Related · [Why did several alerts produce fewer messages?](alert-routing.md)

---

Previous · [How does a product change reach many shoppers?](outbox.md)

Next · [Can a paid order exist without a confirmation email?](order-email.md)
