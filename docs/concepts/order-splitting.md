# Why did one basket produce two orders?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

A notebook and a lamp from different shops travel separately.

```mermaid
flowchart TD
    A["Selected lines"] --> B["Group by seller"]
    B --> C["One order per shop"]
    A -->|Selection empty after split| D["Stop before creating orders"]
```

## Follow the implementation

The cart separates selected lines from those left behind, then groups refreshed items by seller.

[cart_checkout.go · L82–88](../../backend/internal/application/usecase/cart_checkout.go#L82-L88)

```go
if len(cart.Items) == 0 {
	return domain.ErrCartEmpty
}
checkoutItems, remaining := splitCheckoutItems(cart.Items, selected)
if len(checkoutItems) == 0 {
	return domain.ErrNoItemsSelected
}
```

## Outcome and limits

Bundle discounts are worked out per shop, because a bundle only holds one shop's products. Sorting orders by seller stabilizes their order. The payment covers the group. No selected items stops the workflow before an empty order can be written.

[cart_checkout.go · L373–380](../../backend/internal/application/usecase/cart_checkout.go#L373-L380)

```go
orders := make([]model.Order, 0, len(grouped))
for sellerID, groupedItems := range grouped {
	model.ApplyBundles(groupedItems, bundles)
	orders = append(orders, newPendingOrder(clientLanguage(ctx), user, shipping, sellerID, groupedItems, idempotencyKey))
}
sort.Slice(orders, func(i, j int) bool {
	return orders[i].SellerID.Hex() < orders[j].SellerID.Hex()
})
```

## Check it

Trace two distinct seller IDs through the map. Expect two pending orders even though they share one checkout.

[Read the local tests](../../backend/internal/application/usecase/cart_usecase_test.go) for the scope of the assertions.

Related · [Can a shop close after I add a product?](shipping.md)

---

Previous · [Did a timeout create two orders?](idempotency.md)

Next · [Can stock disappear without an order?](transactions.md)
