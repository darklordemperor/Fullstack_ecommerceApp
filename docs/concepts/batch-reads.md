# Why might a large basket be slower than a product list?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

The repository can fetch multiple product IDs in one query.

```mermaid
flowchart TD
    A["Product IDs"] --> B["One batch read"]
    B --> C["Fresh stock decisions"]
```

## Follow the implementation

Checkout reads the products of all lines with it once, then conditionally reserves each line's stock inside its transaction.

[product_repo.go · L219–227](../../backend/internal/adapter/mongodb/repository/product_repo.go#L219-L227)

```go
func (r *ProductRepository) FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error) {
	if len(ids) == 0 {
		return []model.Product{}, nil
	}
	cursor, err := r.collection.Find(ctx, bson.M{"_id": bson.M{"$in": ids}})
	if err != nil {
		return nil, err
	}
	defer cursor.Close(ctx)
```

## Outcome and limits

The read stays one query however many lines there are, while each line still needs its own stock write. A batched read cannot replace that guarded write.

[cart_checkout.go · L327–342](../../backend/internal/application/usecase/cart_checkout.go#L327-L342)

```go
for _, item := range items {
	product := products[item.ProductID]
	if product == nil {
		return nil, nil, domain.ErrProductUnavailable
	}
	fresh, err := cartItemFromProduct(product, item.VariantID, item.Quantity)
	if err != nil {
		return nil, nil, err
	}
	reserved, err := u.products.ReserveStock(ctx, product.ID, item.VariantID, item.Quantity)
	if err != nil {
		return nil, nil, err
	}
	if !reserved {
		return nil, nil, domain.ErrInsufficientStock
	}
```

## Check it

Count the product reads and the stock writes for three distinct lines. Expect one read and three writes.

[Verification source · checkout_test.go](../../backend/internal/application/usecase/checkout_test.go)

Related · [Who gets the last unit?](stock-guard.md)

---

Previous · [Can adding API replicas overload MongoDB?](connection-pool.md)

Next · [Why does the catalog return fewer rows than an admin list?](catalog-pages.md)
