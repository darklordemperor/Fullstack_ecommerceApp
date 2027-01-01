# Can stock disappear without an order?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

A basket can fail after the first reservation.

```mermaid
flowchart TD
    A["Reserve and log"] --> B["Apply discounts and shipping"]
    B --> C["Save orders and cart"]
    B -->|Any write fails| D["Abort the transaction"]
```

## Follow the implementation

The transaction bundles the reservations, inventory history, prices, orders and remaining cart into one database decision.

[cart_checkout.go · L105–121](../../backend/internal/application/usecase/cart_checkout.go#L105-L121)

```go
if err := u.reservations.CreateMany(txCtx, stockReservations); err != nil {
	return err
}
if err := u.appendReservedMovements(txCtx, stockReservations); err != nil {
	return err
}
if err := u.applyCouponStack(
	txCtx, userID, idempotencyKey, couponSelection, orders,
); err != nil {
	return err
}
if err := u.applyPoints(txCtx, userID, checkoutID, points, orders); err != nil {
	return err
}
if err := u.applyShipping(txCtx, orders); err != nil {
	return err
}
```

## Outcome and limits

Every write receives txCtx. Returning an error before commit aborts the group. Payment preparation happens later, so a provider error can leave genuine pending orders.

[cart_checkout.go · L125–134](../../backend/internal/application/usecase/cart_checkout.go#L125-L134)

```go
if err := u.orders.CreateMany(txCtx, orders); err != nil {
	return err
}
cart.Items = remaining
if err := products.refresh(cart); err != nil {
	return err
}
if err := u.carts.Save(txCtx, cart); err != nil {
	return err
}
```

## Check it

Find WithinTransactionThen above these calls. Confirm the same context reaches the cart save. A real rollback check needs the disposable replica set.

[Verification source · checkout_test.go](../../backend/internal/application/usecase/checkout_test.go)

Related · [When may the next buyer proceed?](commit-acknowledgement.md)

---

Previous · [Why did one basket produce two orders?](order-splitting.md)

Next · [Who gets the last unit?](stock-guard.md)
