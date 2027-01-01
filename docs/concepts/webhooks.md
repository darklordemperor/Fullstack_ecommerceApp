# Can repeated provider callbacks pay twice?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Payments and recovery

A payment provider can resend the same event after a network interruption.

```mermaid
flowchart TD
    A["Parse signed event"] --> B["Record receipt"]
    B --> C["Apply once or ignore"]
    B -->|Receipt already recorded| D["Skip duplicate"]
```

## Follow the implementation

The gateway parses the payload and signature. A meaningful event must carry an ID.

[payment_usecase.go · L374–384](../../backend/internal/application/usecase/payment_usecase.go#L374-L384)

```go
func (u *PaymentUsecase) HandleWebhook(ctx context.Context, payload []byte, signature string) error {
	event, err := u.gateway.ParseWebhook(payload, signature)
	if err != nil {
		return err
	}
	if event == nil || (event.Payment == nil && event.Refund == nil) {
		return nil
	}
	if event.ID == "" {
		return ErrPaymentEventID
	}
```

## Outcome and limits

The transaction records a receipt with a purge date before applying effects. A duplicate exits early. Receipt retention is finite and the checkout transition also checks pending state.

[payment_usecase.go · L406–421](../../backend/internal/application/usecase/payment_usecase.go#L406-L421)

```go
err = u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
	// The transaction may run again after a write conflict.
	settled = ""
	if u.events != nil {
		recorded, err := u.events.Record(txCtx, model.PaymentWebhookEvent{
			ID: event.ID, Provider: u.gateway.Provider(),
			Kind: event.Kind, Reference: reference, Status: status,
			ReceivedAt: time.Now().UTC(),
			PurgeAt:    time.Now().UTC().Add(u.eventRetention),
		})
		if err != nil {
			return fmt.Errorf("record payment webhook event: %w", err)
		}
		if !recorded {
			return nil
		}
```

## Check it

Trace the recorded flag and the transaction context. Use payment_usecase_test.go for local doubles. This does not exercise Stripe.

[Read the local tests](../../backend/internal/application/usecase/payment_usecase_test.go) for the scope of the assertions.

Related · [Why does monitoring warn about a paid order?](missing-webhooks.md)

---

Previous · [Why is an order visible after the payment sheet failed?](payment-preparation.md)

Next · [What makes an order paid?](settlement.md)
