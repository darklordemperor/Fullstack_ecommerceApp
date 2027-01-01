# Can a seller preview a CSV before publishing?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A seller uploads up to 200 new product rows.

```mermaid
flowchart TD
    A["Preview rows"] --> B["Shop lock"]
    B --> C["Insert valid products"]
    B -->|Existing name| D["Skip duplicate"]
```

## Follow the implementation

Preview reports invalid cells without creating products. The confirmation path serializes imports for that shop.

[product_import_usecase.go · L50–57](../../backend/internal/application/usecase/product_import_usecase.go#L50-L57)

```go
if req.DryRun {
	result, err := u.withoutKnownNames(ctx, sellerID, *read)
	if err != nil {
		return nil, err
	}
	result.DryRun = true
	return result, nil
}
```

## Outcome and limits

The write path rechecks names, so repeating the file cannot freely create duplicates. Rejected rows stay out. Photos and variants need separate editing.

[product_import_usecase.go · L67–76](../../backend/internal/application/usecase/product_import_usecase.go#L67-L76)

```go
// Two imports of one shop at the same time would not see each other's
// names.
if err := u.imports.LockImports(ctx, sellerID); err != nil {
	return err
}
var err error
if result, err = u.withoutKnownNames(ctx, sellerID, *read); err != nil {
	return err
}
return u.add(ctx, sellerID, sellerDisplayName(seller), result)
```

## Check it

[Integration evidence · product_import_integration_test.go](../../backend/internal/app/product_import_integration_test.go)

Compare the early dry-run return with the lock inside the transaction. Inspect product_import_file_test.go for parsing limits.

Related · [How does a product change reach many shoppers?](outbox.md)

---

Previous · [How can a limited coupon survive simultaneous checkouts?](coupons.md)

Next · [Can yesterday's spreadsheet undo today's sales?](inventory-file.md)
