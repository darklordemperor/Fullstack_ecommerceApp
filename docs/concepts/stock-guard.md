# Who gets the last unit?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

Two buyers can both see one unit.

```mermaid
flowchart TD
    A["Requested quantity"] --> B["Conditional decrement"]
    B -->|Stock matched| C["Reserve units"]
    B -->|No matching unit| D["Insufficient stock"]
```

## Follow the implementation

For an ordinary product MongoDB checks sufficient stock in the same update that subtracts quantity. Variants have a separate guarded branch.

[product_repo.go · L371–378](../../backend/internal/adapter/mongodb/repository/product_repo.go#L371-L378)

```go
result, err := r.collection.UpdateOne(
	ctx,
	bson.M{
		"_id": id, "hidden": notHidden, "stock": bson.M{"$gte": quantity},
		"variants.0": bson.M{"$exists": false},
	},
	bson.M{"$inc": bson.M{"stock": -quantity}, "$set": bson.M{"updated_at": time.Now().UTC()}},
)
```

## Outcome and limits

An unmatched update becomes insufficient stock. Sale allowance checks still follow. A cached product card or an earlier cart read cannot guarantee availability.

[cart_checkout.go · L336–345](../../backend/internal/application/usecase/cart_checkout.go#L336-L345)

```go
reserved, err := u.products.ReserveStock(ctx, product.ID, item.VariantID, item.Quantity)
if err != nil {
	return nil, nil, err
}
if !reserved {
	return nil, nil, domain.ErrInsufficientStock
}
if err := u.claimFlashSale(ctx, user.ID, checkoutID, product, fresh); err != nil {
	return nil, nil, err
}
```

## Check it

Substitute one remaining unit and two successive requests for one. Only the first decrement can match without a restock.

[Verification source · checkout_test.go](../../backend/internal/application/usecase/checkout_test.go)

Related · [Can a fast checkout still oversell?](load-tests.md)

---

Previous · [Can stock disappear without an order?](transactions.md)

Next · [Can two carts lock the same products in opposite order?](product-turns.md)
