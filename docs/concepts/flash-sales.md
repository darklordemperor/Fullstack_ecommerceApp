# Can two customers claim the last discounted unit?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

A flash sale limits both total units and each buyer's allowance.

```mermaid
flowchart TD
    A["Stock reserved"] --> B["Claim limited units"]
    B --> C["Redeem or release"]
    B -->|Limit exceeded| D["Roll back reservation"]
```

## Follow the implementation

Checkout must obtain the claim even after the stock decrement succeeds.

[cart_checkout.go · L340–345](../../backend/internal/application/usecase/cart_checkout.go#L340-L345)

```go
if !reserved {
	return nil, nil, domain.ErrInsufficientStock
}
if err := u.claimFlashSale(ctx, user.ID, checkoutID, product, fresh); err != nil {
	return nil, nil, err
}
```

## Outcome and limits

Settlement redeems on paid status and releases on failure. A failed claim rolls back checkout. Refunds do not reopen the original sale allowance.

[payment_usecase.go · L517–525](../../backend/internal/application/usecase/payment_usecase.go#L517-L525)

```go
if u.flashSales != nil {
	settle := u.flashSales.ReleaseCheckout
	if paymentStatus == model.PaymentStatusPaid {
		settle = u.flashSales.RedeemCheckout
	}
	if err := settle(ctx, checkout.ID); err != nil {
		return fmt.Errorf("settle flash sale units: %w", err)
	}
}
```

## Check it

Compare the checkout ID used to claim and settle. Inspect the flash sale repository for the per-customer counter.

[Integration evidence · flash_sale_integration_test.go](../../backend/internal/app/flash_sale_integration_test.go)

Related · [How can a limited coupon survive simultaneous checkouts?](coupons.md)

---

Previous · [Can a shop close after I add a product?](shipping.md)

Next · [Does editing my address change yesterday's parcel?](address-snapshots.md)
