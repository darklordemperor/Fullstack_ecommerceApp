# Who funds a discount across two shops?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

A shopper combines a shop discount with a platform voucher.

```mermaid
flowchart TD
    A["Reserve eligible discounts"] --> B["Allocate to orders"]
    B --> C["Add shipping"]
    B -->|Invalid stack| D["Stop checkout"]
```

## Follow the implementation

Checkout builds eligible lines, reserves the stack under the checkout key and allocates discounts across the orders.

[cart_coupons.go · L17–33](../../backend/internal/application/usecase/cart_coupons.go#L17-L33)

```go
if selection.LegacyCode == "" &&
	selection.SellerCode == "" &&
	selection.PlatformCode == "" {
	return nil
}
if u.coupons == nil {
	return domain.ErrCouponInvalid
}
lines := couponLinesFromOrders(orders)
stack, err := u.coupons.ReserveStack(
	ctx, userID, selection, checkoutKey, lines,
)
if err != nil {
	return err
}
allocateCouponStackToOrders(orders, stack)
return nil
```

## Outcome and limits

The seller discount precedes the platform discount. Loyalty points come last and the platform pays for them too. Keeping the funding split matters when calculating seller earnings. A failed reservation stops checkout before shipping or order persistence.

[cart_checkout.go · L111–121](../../backend/internal/application/usecase/cart_checkout.go#L111-L121)

```go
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

## Check it

Run `go test ./internal/application/usecase -run TestCheckoutCouponsReservesSellerThenPlatformAndSnapshotsFunding` in backend. Expect the funding and ordering assertions to pass.

[Read the local tests](../../backend/internal/application/usecase/cart_usecase_test.go) for the scope of the assertions.

Related · [When does a sale become withdrawable?](seller-ledger.md)

---

Previous · [Does editing my address change yesterday's parcel?](address-snapshots.md)

Next · [Will a past order be charged again immediately?](buy-again.md)
