# How much comes back for one returned item?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Fulfillment and accounting

A shopper sends back 300 baht of a 1000 baht basket with a 100 baht discount.

```mermaid
flowchart TD
    A["Paid and delivered"] --> B["Eligible lines"]
    B --> C["Refund less discount share"]
    B -->|Outside window| D["Reject request"]
```

## Follow the implementation

The proportional discount is 30 baht, so the item refund is 270 baht. The return window is 14 days from delivery.

[return_usecase.go · L108–119](../../backend/internal/application/usecase/return_usecase.go#L108-L119)

```go
}
now := u.now()
if order.Status != model.OrderStatusDelivered || order.DeliveredAt == nil ||
	now.Sub(order.DeliveredAt.UTC()) > model.ReturnWindow ||
	order.PaymentStatus != model.PaymentStatusPaid {
	return nil, domain.ErrReturnIneligible
}
if refund, err := u.refunds.FindByOrder(ctx, orderID); err != nil {
	return nil, err
} else if refund != nil {
	return nil, domain.ErrReturnIneligible
}
```

## Outcome and limits

Only a whole return includes shipping. An existing refund can prevent a new return. The stored amount is a request value and still needs processing.

[return.go · L133–140](../../backend/internal/domain/model/return.go#L133-L140)

```go
// PartialRefundSatang is what returning items worth itemsSatang (at the
// prices paid, before discounts) refunds: their value less their share of
// the order's discounts. Shipping stays paid; only a whole-order return
// refunds the order total, shipping included.
func PartialRefundSatang(order Order, itemsSatang int64) int64 {
	refund := itemsSatang - ShareOf(order.DiscountSatang, itemsSatang, order.SubtotalSatang)
	return max(0, min(refund, order.TotalSatang))
}
```

## Check it

Compare the formula with ShareOf above it. Run `go test ./internal/domain/model` in backend for the rounding cases.

[Read the local tests](../../backend/internal/application/usecase/return_usecase_test.go) for the scope of the assertions.

Related · [What if the refund confirmation never arrives?](refund-reconciliation.md)

---

Previous · [Who marks a parcel delivered?](parcel-tracking.md)

Next · [Can a shop put the same return back twice?](restocking.md)
