# Can yesterday's spreadsheet undo today's sales?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A seller downloads ten units.

```mermaid
flowchart TD
    A["Compare original stock"] --> B["Reject stale edit or update"]
    B --> C["Queue price changes"]
    B -->|Stock changed since export| D["Reject conflicting quantity"]
```

## Follow the implementation

A sale reduces stock to nine while the seller edits price. Leaving the quantity at ten tells the importer to preserve the current nine.

[product_update_file.go · L233–242](../../backend/internal/application/usecase/product_update_file.go#L233-L242)

```go
change.NewPriceSatang, change.NewStock = row.priceSatang, change.OldStock
if row.stock != row.stockBefore && row.stock != change.OldStock {
	if change.OldStock != row.stockBefore {
		refused := importError(row.row, "stock", model.UpdateCodeStockChanged, strconv.Itoa(change.OldStock))
		return nil, &refused
	}
	change.NewStock = row.stock
}
if change.NewPriceSatang == change.OldPriceSatang && change.NewStock == change.OldStock {
	return nil, nil
```

## Outcome and limits

Changing it to twelve instead conflicts with the changed baseline. Download a fresh file before retrying. Successful price drops still pass through the wishlist notification path.

[product_update_file.go · L139–149](../../backend/internal/application/usecase/product_update_file.go#L139-L149)

```go
for _, product := range changed {
	updated, err := u.products.Update(ctx, product.after.ID, sellerID, product.after)
	if err != nil {
		return err
	}
	if !updated {
		return domain.ErrProductNotOwned
	}
	if err := enqueuePriceDrop(ctx, u.outbox, &product.before, product.after); err != nil {
		return err
	}
```

## Check it

Trace both examples through stockBefore and OldStock. Check that only accepted changes reach the seller-scoped update.

[Read the local tests](../../backend/internal/application/usecase/product_update_file_test.go) for the scope of the assertions.

Related · [Who gets the last unit?](stock-guard.md)

---

Previous · [Can a seller preview a CSV before publishing?](product-import.md)

Next · [Will repeated stock checks send duplicate alerts?](restock-alerts.md)
