# Can a shop close after I add a product?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

A shop can pause new sales while products remain visible.

```mermaid
flowchart TD
    A["Apply coupons"] --> B["Read shop rates"]
    B --> C["Fee or holiday refusal"]
    B -->|Shop closed| D["Abort new checkout"]
```

## Follow the implementation

Checkout reads rates by seller and checks holiday status inside the transaction after applying coupons and loyalty points.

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

## Outcome and limits

The fee threshold uses the order subtotal. The promised dates skip the shop's days off. The fee increases the payable total. A holiday stops new checkout for the group, while an order already placed can still be paid. Each order also keeps the delivery dates it was promised, so a shop that changes its days later does not change them.

[cart_shipping.go · L18–37](../../backend/internal/application/usecase/cart_shipping.go#L18-L37)

```go
rates, err := u.ratesFor(ctx, sellerIDsOf(orders))
if err != nil {
	return err
}
now := time.Now()
for i := range orders {
	rate := rates[orders[i].SellerID]
	if rate.HolidayUntil != "" {
		return domain.ErrShopOnHoliday
	}
	fee := rate.FeeFor(orders[i].SubtotalSatang)
	orders[i].ShippingCostSatang = fee
	orders[i].TotalSatang += fee
	orders[i].Total = satangToBaht(orders[i].TotalSatang)
	estimate := rate.Delivery.Estimate(now, "", rate.DaysOff)
	orders[i].EstimatedDeliveryFrom, orders[i].EstimatedDeliveryUntil = estimate.From, estimate.Until
	if estimate.ShipBy != "" {
		orders[i].ShipBy, orders[i].ShipAlert = estimate.ShipBy, model.ShipAlertShop
	}
}
```

## Check it

Trace a nonempty HolidayUntil to the early return before adding the fee. Compare the shipping quote with the final transaction.

[Verification source · shipping_test.go](../../backend/internal/application/usecase/shipping_test.go)

Related · [Why did one basket produce two orders?](order-splitting.md)

---

Previous · [Why reject a price of 10.005 baht?](money.md)

Next · [Can two customers claim the last discounted unit?](flash-sales.md)
