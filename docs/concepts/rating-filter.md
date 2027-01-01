# Does sorting by stars remove poorly rated products?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A customer wants only products rated four stars or higher.

```mermaid
flowchart TD
    A["Minimum stars"] --> B["Validate integer"]
    B --> C["Filter before paging"]
    B -->|Outside one to five| D["Validation error"]
```

## Follow the implementation

The optional min_rating value accepts whole numbers from one through five. Omitting it leaves the filter off.

[product_handler.go · L57–68](../../backend/internal/adapter/http/handler/product_handler.go#L57-L68)

```go
func queryMinRating(c *gin.Context) (int, bool) {
	raw := strings.TrimSpace(c.Query("min_rating"))
	if raw == "" {
		return 0, true
	}
	stars, err := strconv.Atoi(raw)
	if err != nil || stars < 1 || stars > 5 {
		httpx.ValidationError(c, map[string]string{"min_rating": "must be 1 to 5"})
		return 0, false
	}
	return stars, true
}
```

## Outcome and limits

A rating sort changes order. The minimum adds a database condition, excluding unrated items. An invalid value produces field validation feedback.

[product_repo.go · L94–100](../../backend/internal/adapter/mongodb/repository/product_repo.go#L94-L100)

```go
	filter["category"] = query.Category
}
price := bson.M{}
if query.MinRating > 0 {
	filter["rating_average"] = bson.M{"$gte": query.MinRating}
}
if query.MinPriceSatang != nil {
```

## Check it

[Integration evidence · rating_filter_integration_test.go](../../backend/internal/app/rating_filter_integration_test.go)

Compare values 4 and 4.5 through the parser. The dedicated `TestCatalogRatingFilter` case passed with the disposable MongoDB fixture on December 24, 2026.

Related · [Why does the catalog return fewer rows than an admin list?](catalog-pages.md)

---

Previous · [Can a user report somebody else's private chat?](moderation.md)

Next · [Can I keep asking a shop the same public question?](product-questions.md)
