# Can two carts lock the same products in opposite order?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

Two shoppers pick the same products in reverse order.

```mermaid
flowchart TD
    A["Sort unique IDs"] --> B["Take local turns"]
    B --> C["Proceed or release"]
    B -->|Context cancelled| D["Release acquired turns"]
```

## Follow the implementation

Sorting and removing duplicates gives both requests a consistent acquisition order within one process.

[product_turns.go · L36–44](../../backend/internal/application/usecase/product_turns.go#L36-L44)

```go
func (p *productTurns) take(ctx context.Context, products []model.ID) (func(), error) {
	products = slices.Clone(products)
	slices.Sort(products)
	products = slices.Compact(products)
	held := make([]model.ID, 0, len(products))
	giveBack := sync.OnceFunc(func() {
		for _, id := range held {
			p.leave(id, true)
		}
```

## Outcome and limits

A cancelled waiter releases held turns. This reduces repeat work on hot products. Other replicas have their own channels and depend on the database guard.

[product_turns.go · L46–54](../../backend/internal/application/usecase/product_turns.go#L46-L54)

```go
for _, id := range products {
	select {
	case p.join(id).taken <- struct{}{}:
		held = append(held, id)
	case <-ctx.Done():
		p.leave(id, false)
		giveBack()
		return nil, ctx.Err()
	}
```

## Check it

Inspect the cancellation branch for both the waiting ID and the held set. Run `go test ./internal/application/usecase -run ProductTurns` in backend.

[Read the local tests](../../backend/internal/application/usecase/product_turns_test.go) for the scope of the assertions.

Related · [Who gets the last unit?](stock-guard.md)

---

Previous · [Who gets the last unit?](stock-guard.md)

Next · [When may the next buyer proceed?](commit-acknowledgement.md)
