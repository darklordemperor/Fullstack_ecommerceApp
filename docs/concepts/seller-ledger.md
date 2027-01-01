# When does a sale become withdrawable?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Fulfillment and accounting

A shop delivering a 100 baht item with no discount or shipping earns 95 baht at the default 500 basis points, or 5 percent.

```mermaid
flowchart TD
    A["Delivered sale"] --> B["Hold and adjustments"]
    B --> C["Available balance"]
```

## Follow the implementation

The default hold lasts seven days.

[config.go · L261–262](../../backend/internal/platform/config/config.go#L261-L262)

```go
PlatformCommissionBPS: getEnvInt("PLATFORM_COMMISSION_BPS", 500),
PayoutHoldDays:        getEnvInt("PAYOUT_HOLD_DAYS", 7),
```

## Outcome and limits

Refunds reverse earnings. A partial reversal recomputes commission and leaves shipping alone. The balance can turn negative. Admins record an external payout reference, the API does not transfer funds.

[payout_usecase.go · L94–106](../../backend/internal/application/usecase/payout_usecase.go#L94-L106)

```go
	SellerID: sale.SellerID, Kind: model.LedgerKindRefundReversal, OrderID: orderID,
	ItemsSatang: -sale.ItemsSatang, CommissionSatang: -sale.CommissionSatang,
	ShippingSatang: -sale.ShippingSatang, NetSatang: -sale.NetSatang,
	AvailableAt: now, CreatedAt: now,
}
if order.Status != model.OrderStatusRefunded {
	items := order.RefundedItemsSatang -
		model.ShareOf(order.SellerDiscountSatang, order.RefundedItemsSatang, order.SubtotalSatang)
	items = max(0, min(items, sale.ItemsSatang))
	commission := min((items*int64(u.commissionBPS)+5000)/10000, sale.CommissionSatang)
	reversal.ItemsSatang, reversal.CommissionSatang = -items, -commission
	reversal.ShippingSatang, reversal.NetSatang = 0, -(items - commission)
}
```

## Check it

Inspect the signs on reversal fields and compare a whole refund with a partial one in payout_usecase_test.go.

[Verification source · payout_usecase_test.go](../../backend/internal/application/usecase/payout_usecase_test.go)

Related · [How much comes back for one returned item?](returns.md)

---

Previous · [What if the refund confirmation never arrives?](refund-reconciliation.md)

Next · [Which day gets a late-night sale?](sales-report.md)
