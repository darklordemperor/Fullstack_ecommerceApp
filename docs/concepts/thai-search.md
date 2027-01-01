# Why can part of a Thai name match?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A shopper types part of a longer Thai name without spaces.

```mermaid
flowchart TD
    A["Split terms"] --> B["Literal Thai match"]
    B --> C["Weighted relevance"]
```

## Follow the implementation

Thai terms become escaped substring matches. Non-Thai words can also use the text index.

[catalog_search.go · L26–40](../../backend/internal/adapter/mongodb/repository/catalog_search.go#L26-L40)

```go
for _, term := range model.SearchTerms(search) {
	if !strings.ContainsFunc(term, isThai) {
		words = append(words, term)
		continue
	}
	pattern := bson.Regex{Pattern: regexp.QuoteMeta(term), Options: "i"}
	anyField := make(bson.A, 0, len(fields))
	for _, field := range fields {
		anyField = append(anyField, bson.M{field: pattern})
	}
	substrings = append(substrings, bson.M{"$or": anyField})
}
if len(words) > 0 {
	filter["$text"] = bson.M{"$search": strings.Join(words, " ")}
}
```

## Outcome and limits

A name match weighs eight, a prefix adds four, category adds three and description one. Literal matching does not correct Thai spelling and may require scanning more candidates.

[search_ranking.go · L16–22](../../backend/internal/adapter/mongodb/repository/search_ranking.go#L16-L22)

```go
const (
	rankNameMatch        = 8
	rankNamePrefix       = 4
	rankCategoryMatch    = 3
	rankDescriptionMatch = 1
	rankTextScoreFactor  = 2
)
```

## Check it

Compare the Thai branch with the text query. Check the rank weights before interpreting a popularity tie.

[Read the local tests](../../backend/internal/adapter/mongodb/repository/catalog_search_test.go) for the scope of the assertions.

Related · [Does sorting by stars remove poorly rated products?](rating-filter.md)

---

Previous · [Can I close my account with a pending order?](erasure.md)

Next · [Why does the app wait before suggesting products?](suggestions.md)
