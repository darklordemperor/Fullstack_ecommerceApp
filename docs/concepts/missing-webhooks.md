# Why does monitoring warn about a paid order?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Observability

A customer eventually pays successfully but the normal notification path may have failed.

```mermaid
flowchart TD
    A["Provider lookup"] --> B["Recovered payment"]
    B --> C["Warning over one hour"]
```

## Follow the implementation

The API can discover settlement by looking up the provider payment.

[payment_recovery.go · L17–29](../../backend/internal/application/usecase/payment_recovery.go#L17-L29)

```go
func (u *PaymentUsecase) recoverPayment(ctx context.Context, reference string) (bool, error) {
	payment, err := u.gateway.FindPayment(ctx, reference)
	if err != nil {
		return false, fmt.Errorf("ask the provider about a payment in progress: %w", err)
	}
	if payment == nil || payment.Status != model.PaymentStatusPaid {
		return false, nil
	}
	settled := ""
	err = u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		var err error
		settled, err = u.applyPaymentEvent(txCtx, payment)
		return err
```

## Outcome and limits

EcommercePaymentWebhooksMissing watches increases in recovered payment results over one hour. A recovery indicates an alternate path was needed. It does not establish why the callback failed or authorize another charge.

[alerts.yml · L116–124](../../monitoring/alerts.yml#L116-L124)

```yaml
- alert: EcommercePaymentWebhooksMissing
  expr: |
    sum(increase(payments_total{job="ecommerce-backend",result="recovered"}[1h])) > 0
  labels:
    severity: warning
  annotations:
    summary: "Paid orders are found only by asking the provider"
    description: "At least one payment webhook never arrived. Orders are still settled, but only after their reservation time."
    runbook: docs/observability-runbook.md#ecommercepaymentwebhooksmissing
```

## Check it

[Verification source · alerts.test.yml](../../monitoring/alerts.test.yml)

Compare FindPayment with the result filter in the rule. Consult the incident runbook and inspect provider configuration without replaying live events.

Related · [What makes an order paid?](settlement.md)

---

Previous · [How slow is the slowest five percent of requests?](latency.md)

Next · [Why did several alerts produce fewer messages?](alert-routing.md)
