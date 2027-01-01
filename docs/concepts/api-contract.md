# What must a checkout client send?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Verification and delivery

The OpenAPI contract describes a checkout under the versioned server base.

```mermaid
flowchart TD
    A["Versioned POST"] --> B["Validate retry key"]
    B --> C["Bind optional selection"]
    B -->|Invalid key| D["400 bad request"]
```

## Follow the implementation

An empty selection can mean the entire cart. Clients need the idempotency header even when the body is omitted.

[openapi.yaml · L1380–1391](../../backend/api/openapi.yaml#L1380-L1391)

```yaml
/cart/checkout:
  post:
    tags: [cart]
    summary: Check out selected cart items (empty selection = whole cart)
    description: Atomically reserves stock and creates pending-payment orders.
    parameters:
      - $ref: "#/components/parameters/IdempotencyKey"
      - $ref: "#/components/parameters/AcceptLanguage"
    requestBody:
      content:
        application/json:
          schema: { $ref: "#/components/schemas/CartCheckoutRequest" }
```

## Outcome and limits

The handler trims the key and checks length from 16 through 128. The Go length operation counts bytes. Matching routes alone cannot prove that every schema constraint matches runtime validation.

[cart_handler.go · L225–236](../../backend/internal/adapter/http/handler/cart_handler.go#L225-L236)

```go
func bindIdempotencyKey(c *gin.Context) (string, bool) {
	key := strings.TrimSpace(c.GetHeader("Idempotency-Key"))
	if len(key) < 16 || len(key) > 128 {
		httpx.Error(
			c,
			http.StatusBadRequest,
			httpx.CodeValidation,
			"Idempotency-Key header must contain 16-128 characters",
		)
		return "", false
	}
	return key, true
```

## Check it

[Integration evidence · checkout_retry_integration_test.go](../../backend/internal/app/checkout_retry_integration_test.go)

Compare the header reference with its parameter definition and the length condition. Use ASCII synthetic keys when inspecting examples.

Related · [Did a timeout create two orders?](idempotency.md)

---

Previous · [Why did several alerts produce fewer messages?](alert-routing.md)

Next · [Does a passing unit suite cover real database behavior?](backend-ci.md)
