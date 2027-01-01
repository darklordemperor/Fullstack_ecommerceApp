# Why might Stripe receive no request during an outage?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

A circuit breaker stops repeated calls to a failing dependency.

```mermaid
flowchart TD
    A["Repeated provider failures"] --> B["Temporarily open"]
    B --> C["One trial call"]
    B -->|Trial fails| D["Reopen circuit"]
```

## Follow the implementation

The Stripe gateway sets five seconds per attempt, one retry and a threshold of five qualifying consecutive failures.

[gateway.go · L34–41](../../backend/internal/adapter/payment/gateway.go#L34-L41)

```go
const (
	stripeHTTPTimeout = 5 * time.Second
	stripeRetries     = 1
	// After this many consecutive provider failures the gateway stops
	// calling Stripe for stripeOpenFor, then lets one probe through.
	stripeBreakerThreshold = 5
	stripeOpenFor          = 30 * time.Second
)
```

## Outcome and limits

After 30 seconds open, one probe may try again. Other callers fail fast during that probe. This local protection cannot settle an unknown payment, so retain the checkout reference.

[breaker.go · L63–76](../../backend/internal/adapter/resilience/breaker.go#L63-L76)

```go
switch b.state {
case open:
	if b.now().Sub(b.openedAt) < b.OpenFor {
		return false
	}
	b.state = halfOpen
	b.probing = true
	return true
case halfOpen:
	if b.probing {
		return false // one probe at a time
	}
	b.probing = true
	return true
```

## Check it

Run `go test ./internal/adapter/resilience` in backend. Compare the half-open branch with the gateway's guarded operations.

[Verification source · breaker_test.go](../../backend/internal/adapter/resilience/breaker_test.go)

Related · [What if the refund confirmation never arrives?](refund-reconciliation.md)

---

Previous · [Who spends the last request token?](redis-buckets.md)

Next · [Why does the host database URL fail in a container?](compose.md)
