# Why does the app wait before suggesting products?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

After a 300 ms pause the app can request suggestions.

```mermaid
flowchart TD
    A["Typing pause"] --> B["Validate length"]
    B --> C["Products and shops"]
    B -->|Outside length bounds| D["Reject query"]
```

## Follow the implementation

The API counts characters and accepts 2 through 60, returning at most six products and three shops.

[search_suggestion.go · L3–8](../../backend/internal/domain/model/search_suggestion.go#L3-L8)

```go
const (
	MinSuggestionQuery  = 2
	MaxSuggestionQuery  = 60
	MaxSuggestedProduct = 6
	MaxSuggestedShop    = 3
)
```

## Outcome and limits

Short input cannot produce a valid remote query. Category matches and the eight recent searches belong to the device. Signing out clears recent terms.

[search_suggestion_usecase.go · L22–32](../../backend/internal/application/usecase/search_suggestion_usecase.go#L22-L32)

```go
func (u *SearchSuggestionUsecase) Suggest(ctx context.Context, typed string) (*model.SearchSuggestions, error) {
	text := strings.Join(strings.Fields(typed), " ")
	result := &model.SearchSuggestions{Products: []model.ProductSuggestion{}, Shops: []model.ShopSuggestion{}}
	if length := utf8.RuneCountInString(text); length < model.MinSuggestionQuery || length > model.MaxSuggestionQuery {
		return result, nil
	}
	products, err := u.suggestions.Products(ctx, text, model.MaxSuggestedProduct)
	if err != nil {
		return nil, err
	}
	shops, err := u.suggestions.Shops(ctx, text, model.MaxSuggestedShop)
```

## Check it

Compare the rune count with the constants. Inspect search_suggestion_usecase_test.go for boundary inputs including Thai.

[Read the local tests](../../backend/internal/application/usecase/search_suggestion_usecase_test.go) for the scope of the assertions.

Related · [Can two visitors share the same catalog response?](public-cache.md)

---

Previous · [Why can part of a Thai name match?](thai-search.md)

Next · [Can one basket reveal what another person bought?](recommendations.md)
