# What makes an order paid?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Payments and recovery

A phone closing the payment sheet cannot establish settlement.

```mermaid
flowchart TD
    A["Match reference and THB amount"] --> B["Commit reservations"]
    B --> C["Transition pending checkout"]
    A -->|Amount or currency differs| D["Reject payment event"]
```

## Follow the implementation

The server resolves the provider reference and compares amount in satang and currency before accepting the event.

[payment_recovery.go · L51–62](../../backend/internal/application/usecase/payment_recovery.go#L51-L62)

```go
checkout, err := u.checkouts.FindByPaymentReference(ctx, payment.Reference)
if err != nil {
	return "", err
}
if checkout == nil {
	return "", ErrPaymentNotFound
}
if payment.AmountSatang != checkout.TotalSatang || payment.Currency != "thb" {
	return "", ErrPaymentMismatch
}
return settledBy(checkout.PaymentStatus, payment.Status),
	u.applyPaymentStatusInTransaction(ctx, checkout, payment.Status)
```

## Outcome and limits

A paid result commits inventory and transitions from pending inside one transaction. A mismatch leaves the order unresolved for investigation. A failed payment takes the cancellation branch.

[payment_usecase.go · L468–483](../../backend/internal/application/usecase/payment_usecase.go#L468-L483)

```go
if paymentStatus == model.PaymentStatusPaid {
	orderStatus = model.OrderStatusPaid
	if u.inventory != nil {
		if err := u.inventory.Commit(ctx, checkout.ID); err != nil {
			return err
		}
	}
} else {
	orderStatus = model.OrderStatusCancelled
}
changed, err := u.checkouts.TransitionPaymentStatus(
	ctx,
	checkout.ID,
	model.PaymentStatusPending,
	paymentStatus,
)
```

## Check it

Follow the amount mismatch return. Check that neither inventory commit nor a paid order update is reachable on that branch.

[Read the local tests](../../backend/internal/application/usecase/payment_usecase_test.go) for the scope of the assertions.

Related · [Can stock disappear without an order?](transactions.md)

---

Previous · [Can repeated provider callbacks pay twice?](webhooks.md)

Next · [What if payment succeeds just before the hold expires?](expiry.md)
