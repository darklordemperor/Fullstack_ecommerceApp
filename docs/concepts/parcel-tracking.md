# Who marks a parcel delivered?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Fulfillment and accounting

A shop enters tracking information when shipping.

```mermaid
flowchart TD
    A["Carrier events"] --> B["Fulfillment transition"]
    B --> C["Seller sale"]
```

## Follow the implementation

For supported carriers a worker follows the parcel and requests the same delivery transition used by sellers.

[parcel_tracking.go · L77–92](../../backend/internal/application/usecase/parcel_tracking.go#L77-L92)

```go
// The order's own "delivered" step says it already.
arrived := func(event model.ParcelEvent) bool { return event.Status == model.ParcelDelivered }
delivered := slices.ContainsFunc(events, arrived)
events = slices.DeleteFunc(events, arrived)
same := func(a, b model.ParcelEvent) bool { return a.Status == b.Status && a.At.Equal(b.At) }
if len(events) > 0 && !slices.EqualFunc(events, order.ParcelEvents, same) {
	if err := w.parcels.SaveParcelEvents(ctx, order.ID, events); err != nil {
		return fmt.Errorf("save parcel steps: %w", err)
	}
}
if !delivered {
	return nil
}
err = w.orders.UpdateFulfillment(ctx, order.SellerID, order.ID,
	model.FulfillmentRequest{Status: model.OrderStatusDelivered})
if errors.Is(err, ErrInvalidOrderTransition) {
```

## Outcome and limits

Delivery books a seller sale in the transaction. The default tracker is none. The development fake handles Demo Express only. Other carriers need manual updates and exchanges are outside the tracker.

[order_usecase.go · L193–200](../../backend/internal/application/usecase/order_usecase.go#L193-L200)

```go
if req.Status == model.OrderStatusDelivered && u.sales != nil {
	delivered := *order
	deliveredAt := time.Now().UTC()
	delivered.Status, delivered.DeliveredAt = model.OrderStatusDelivered, &deliveredAt
	if err := u.sales.RecordSale(txCtx, delivered); err != nil {
		return err
	}
}
```

## Check it

Check that the worker calls UpdateFulfillment instead of writing the status itself. Inspect parcel_tracking_test.go for the fake path.

[Read the local tests](../../backend/internal/application/usecase/parcel_tracking_test.go) for the scope of the assertions.

Related · [When does a sale become withdrawable?](seller-ledger.md)

---

Previous · [Why is the receipt button unavailable?](receipts.md)

Next · [How much comes back for one returned item?](returns.md)
