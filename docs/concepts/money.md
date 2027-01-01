# Why reject a price of 10.005 baht?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

One baht contains 100 satang.

```mermaid
flowchart TD
    A["Baht input"] --> B["Whole satang"]
    B --> C["Shipping and total"]
    A -->|Fractional satang| D["Reject price"]
```

## Follow the implementation

The conversion accepts tiny floating point noise but rejects meaningful fractions of a satang. A 10.25 baht price becomes 1025.

[money.go · L18–24](../../backend/internal/application/usecase/money.go#L18-L24)

```go
	scaled := value * 100
	rounded := math.Round(scaled)
	if math.Abs(scaled-rounded) > 0.000001 {
		return 0, ErrInvalidMoney
	}
	return int64(rounded), nil
}
```

## Outcome and limits

Shipping is added in integer units and the display amount is derived afterward. Rounding each intermediate display value independently could change a payment total.

[cart_shipping.go · L26–30](../../backend/internal/application/usecase/cart_shipping.go#L26-L30)

```go
	fee := rate.FeeFor(orders[i].SubtotalSatang)
	orders[i].ShippingCostSatang = fee
	orders[i].TotalSatang += fee
	orders[i].Total = satangToBaht(orders[i].TotalSatang)
}
```

## Check it

Compare 1025 with 1000.5 after scaling the two examples. Inspect money_test.go for precision boundaries.

[Read the local tests](../../backend/internal/application/usecase/money_test.go) for the scope of the assertions.

Related · [How much comes back for one returned item?](returns.md)

---

Previous · [When may the next buyer proceed?](commit-acknowledgement.md)

Next · [Can a shop close after I add a product?](shipping.md)
