# What if payment succeeds just before the hold expires?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Payments and recovery

The normal hold lasts 15 minutes and the default sweep interval is 15 seconds.

```mermaid
flowchart TD
    A["Expired hold"] --> B["Consult provider"]
    B -->|Cancelled safely| C["Release unpaid stock"]
    B -->|Verified paid| E["Recover settlement"]
    B -->|Provider still processing| D["Keep stock reserved"]
```

## Follow the implementation

Expiry tries cancellation and checks an in-progress payment so a missed webhook need not release paid stock.

[config.go · L230–232](../../backend/internal/platform/config/config.go#L230-L232)

```go
CheckoutReservationTTL:    time.Duration(getEnvInt("CHECKOUT_RESERVATION_TTL_MINUTES", 15)) * time.Minute,
ReservationRetention:      time.Duration(getEnvInt("STOCK_RESERVATION_RETENTION_HOURS", 720)) * time.Hour,
ReservationSweepInterval:  time.Duration(getEnvInt("STOCK_RESERVATION_SWEEP_SECONDS", 15)) * time.Second,
```

## Outcome and limits

A recovered payment or lookup error interrupts release. Cancellation must also succeed safely. Processing payments can keep stock held longer than the advertised window.

[stock_reservation_usecase.go · L253–265](../../backend/internal/application/usecase/stock_reservation_usecase.go#L253-L265)

```go
err := u.payments.CancelIntent(ctx, checkout.PaymentReference)
if errors.Is(err, domain.ErrPaymentInProgress) {
	if u.recoverPayment != nil {
		if settled, err := u.recoverPayment(ctx, checkout.PaymentReference); err != nil || settled {
			return false, err
		}
	}
	// The provider is still taking the money: the stock stays
	// reserved until its webhook or the next look here decides.
	slog.InfoContext(ctx, "checkout expiry deferred while its payment is in progress",
		"checkout_id", checkout.ID.Hex())
	return false, nil
}
```

## Check it

Check the early return on settlement or error and the cancellation call below it. The sweep interval alone cannot predict release time.

[Verification source · stock_reservation_usecase_test.go](../../backend/internal/application/usecase/stock_reservation_usecase_test.go)

Related · [Who gets the last unit?](stock-guard.md)

---

Previous · [What makes an order paid?](settlement.md)

Next · [Why is the sold count behind a paid order?](sales-projection.md)
