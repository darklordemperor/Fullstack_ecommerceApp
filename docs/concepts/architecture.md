# Who decides whether an order can be placed?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Service boundaries

The checkout button starts a request.

```mermaid
flowchart TD
    A["Gin handler"] --> B["CartUsecase"]
    B --> C["Domain contracts"]
```

## Follow the implementation

Gin extracts the signed-in customer and passes a selection to Go business logic. The same process contains several workflows, each using interfaces for storage.

[cart_handler.go · L167–174](../../backend/internal/adapter/http/handler/cart_handler.go#L167-L174)

```go
count, cart, err := h.cart.CheckoutCoupons(
	usecase.WithClientLanguage(c.Request.Context(), c.GetHeader("Accept-Language")), c.MustGet("user_id").(model.ID),
	req.selected, idempotencyKey, req.coupons, req.addressID, req.notes, req.points,
)
if err != nil {
	respondError(c, err)
	return
}
```

## Outcome and limits

The architecture test forbids imports back into delivery and wiring. MongoDB implements those interfaces at the edge. An import check cannot prove the stock rule itself.

[architecture_test.go · L135–141](../../backend/internal/architecture/architecture_test.go#L135-L141)

```go
switch {
case strings.HasPrefix(file, "internal/domain/"):
	forbidden = []string{"internal/adapter/", "internal/app/", "internal/application/", "internal/platform/"}
case strings.HasPrefix(file, "internal/application/"):
	forbidden = []string{"internal/adapter/", "internal/app/", "internal/platform/"}
case strings.HasPrefix(file, "internal/adapter/"):
	forbidden = []string{"internal/app/"}
```

## Check it

[Verification source · architecture_test.go](../../backend/internal/architecture/architecture_test.go)

Trace the error return before payment preparation. Run `go test ./internal/architecture` in backend to check import direction.

Related · [Does a passing unit suite cover real database behavior?](backend-ci.md)

---

Previous · [Walkthrough index](../concepts.md#guide-index)

Next · [How does a cart get a database and a payment service?](wiring.md)
