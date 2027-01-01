# Does editing my address change yesterday's parcel?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

Checkout looks for an explicit entry in the buyer's own address book.

```mermaid
flowchart TD
    A["Choose owned address"] --> B["Copy shipping details"]
    B --> C["Pending order"]
    A -->|Unknown explicit ID| D["Reject selection"]
```

## Follow the implementation

Otherwise it chooses the default, with a legacy text fallback for accounts without entries.

[address_usecase.go · L225–239](../../backend/internal/application/usecase/address_usecase.go#L225-L239)

```go
func ShippingAddressFor(user *model.User, addressID model.ID) (model.ShippingAddress, error) {
	var snapshot model.ShippingAddress
	switch {
	case !addressID.IsZero():
		index := addressIndex(user.Addresses, addressID)
		if index < 0 {
			return model.ShippingAddress{}, domain.ErrAddressNotFound
		}
		snapshot = user.Addresses[index].Snapshot()
	case len(user.Addresses) > 0:
		index := defaultIndex(user.Addresses)
		if index < 0 {
			index = 0
		}
		snapshot = user.Addresses[index].Snapshot()
```

## Outcome and limits

The order keeps a copy alongside a formatted address. Editing the profile does not redirect that parcel. An unknown explicit ID fails instead of quietly using another destination.

[cart_checkout.go · L477–486](../../backend/internal/application/usecase/cart_checkout.go#L477-L486)

```go
return model.Order{
	CustomerID: user.ID, CustomerName: user.Name + " " + user.Lastname,
	SellerID: sellerID, SellerName: sellerName, Items: items,
	SubtotalSatang: totalSatang, Total: satangToBaht(totalSatang), TotalSatang: totalSatang,
	CouponApplications: []model.OrderCouponApplication{},
	Status:             model.OrderStatusPendingPayment, PaymentStatus: model.PaymentStatusPending,
	DeliveryAddress: shipping.Formatted(), ShippingAddress: &shipping,
	ShippingMethod:     "standard",
	ShippingCostSatang: 0, IdempotencyKey: idempotencyKey, Language: language,
}
```

## Check it

Compare the two stored address fields and the unknown-ID branch. Inspect TestCheckoutSnapshotsChosenAddressAndRejectsKeyReuseWithAnotherAddress in checkout_test.go.

[Verification source · checkout_test.go](../../backend/internal/application/usecase/checkout_test.go)

Related · [Did a timeout create two orders?](idempotency.md)

---

Previous · [Can two customers claim the last discounted unit?](flash-sales.md)

Next · [Who funds a discount across two shops?](coupon-stacking.md)
