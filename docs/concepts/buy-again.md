# Will a past order be charged again immediately?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

Buy again prepares a new basket at current prices.

```mermaid
flowchart TD
    A["Past order"] --> B["Check remaining capacity"]
    B --> C["Update cart"]
    B -->|Item unavailable| D["Report missing line"]
```

## Follow the implementation

With three units in stock and one already in the cart, a request for four more can add only two.

[application.go · L978–982](../../backend/internal/app/application.go#L978-L982)

```go
orders.GET("/:id", unchanged, h.order.CustomerOrder)
orders.POST("/:id/refund-requests", h.refund.Create)
orders.POST("/:id/payment", h.payment.RetryOrderPayment)
orders.POST("/:id/cancel", h.payment.CancelOrder)
orders.POST("/:id/buy-again", h.cart.BuyAgain)
```

## Outcome and limits

Unavailable variants, sold-out items and partial quantities produce line-level feedback. No new order or payment follows until the customer reviews and submits the basket.

[buy_again_usecase.go · L65–84](../../backend/internal/application/usecase/buy_again_usecase.go#L65-L84)

```go
added := min(wanted, stock-inCart)
if added <= 0 {
	return 0, model.BuyAgainSoldOut, nil
}
item, err := cartItemFromProduct(product, variantID, inCart+added)
if errors.Is(err, domain.ErrVariantNotFound) || errors.Is(err, domain.ErrVariantRequired) {
	return 0, model.BuyAgainUnavailable, nil
}
if err != nil {
	return 0, "", err
}
if index >= 0 {
	cart.Items[index] = item
} else {
	cart.Items = append(cart.Items, item)
}
if added < wanted {
	return added, model.BuyAgainFewerLeft, nil
}
return added, "", nil
```

## Check it

Trace the example through the minimum and the fewer-left branch. Compare with buy_again_usecase_test.go.

[Read the local tests](../../backend/internal/application/usecase/buy_again_usecase_test.go) for the scope of the assertions.

Related · [Who gets the last unit?](stock-guard.md)

---

Previous · [Who funds a discount across two shops?](coupon-stacking.md)

Next · [Why is an order visible after the payment sheet failed?](payment-preparation.md)
