# Why is the sold count behind a paid order?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Payments and recovery

Many shoppers buying one product would contend on its counter.

```mermaid
flowchart TD
    A["Paid order"] --> B["Pending sales event"]
    B --> C["Worker updates counts"]
    B -->|Worker unavailable| D["Keep pending work"]
```

## Follow the implementation

Payment records work in its own transaction. A projection is a separate read value derived afterward.

[payment_usecase.go · L544–551](../../backend/internal/application/usecase/payment_usecase.go#L544-L551)

```go
if paymentStatus == model.PaymentStatusPaid &&
	u.products != nil {
	if err := u.products.RecordPaidSales(
		ctx, checkout.ID, checkout.OrderIDs,
	); err != nil {
		return err
	}
}
```

## Outcome and limits

The worker applies counts transactionally on a default five-second cycle. A stopped worker leaves older popularity figures even though payment is final. Use the order for payment status.

[sales_projection.go · L49–58](../../backend/internal/application/usecase/sales_projection.go#L49-L58)

```go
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
```

## Check it

Inspect RecordPaidSales in product_repo.go for the pending record and ApplyPaidSales for its completion. Do not infer a five-second guarantee.

[Integration evidence · sales_projection_integration_test.go](../../backend/internal/app/sales_projection_integration_test.go)

Related · [Can the site answer requests while background work stops?](process-roles.md)

---

Previous · [What if payment succeeds just before the hold expires?](expiry.md)

Next · [Why is the receipt button unavailable?](receipts.md)
