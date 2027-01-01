# Why does the catalog return fewer rows than an admin list?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

A storefront request has its own paging rules.

```mermaid
flowchart TD
    A["Validate limit"] --> B["Sort and skip"]
    B --> C["Catalog page"]
```

## Follow the implementation

A missing or out-of-range limit falls back to 20, and the catalog accepts at most 50. The page number determines how many matching rows to skip.

[product_repo.go · L112–121](../../backend/internal/adapter/mongodb/repository/product_repo.go#L112-L121)

```go
if query.Limit < 1 || query.Limit > 50 {
	query.Limit = 20
}
total, err := r.countVisible(ctx, filter)
if err != nil {
	return nil, err
}
filter["hidden"] = notHidden
skip, limit := int64((query.Page-1)*query.Limit), int64(query.Limit)
var cursor *mongo.Cursor
```

## Outcome and limits

A new product can shift offset boundaries while browsing. Deep offsets can also require more work. Do not apply the generic 100-row administrative maximum here.

[product_repo.go · L132–139](../../backend/internal/adapter/mongodb/repository/product_repo.go#L132-L139)

```go
	})
} else {
	cursor, err = r.collection.Find(ctx, filter, options.Find().
		SetSort(productSort(query.Sort, textSearch)).SetSkip(skip).SetLimit(limit))
}
if err != nil {
	return nil, err
}
```

## Check it

[Integration evidence · catalog_ranking_integration_test.go](../../backend/internal/app/catalog_ranking_integration_test.go)

Substitute page three and limit 20 to get a skip of 40. Compare the ordinary sort path with the relevance aggregation.

Related · [Can a late page overwrite a new search?](paging.md)

---

Previous · [Why might a large basket be slower than a product list?](batch-reads.md)

Next · [Can two visitors share the same catalog response?](public-cache.md)
