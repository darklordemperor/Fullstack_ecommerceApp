# Why can checkout get a busy response?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Service boundaries

A burst of shoppers can occupy every available slot.

```mermaid
flowchart TD
    A["Arrival"] --> B["Wait for local capacity"]
    B --> C["Proceed or 503"]
    B -->|No capacity| D["503 after wait"]
```

## Follow the implementation

Each process defaults to 200 concurrent requests and a 200 ms admission wait.

[config.go · L203–204](../../backend/internal/platform/config/config.go#L203-L204)

```go
MaxInFlightRequests:    getEnvInt("MAX_IN_FLIGHT_REQUESTS", 200),
LoadShedWait:           time.Duration(getEnvInt("LOAD_SHED_WAIT_MS", 200)) * time.Millisecond,
```

## Outcome and limits

A refusal saves database work. This is a local concurrency ceiling, separate from a caller's rate budget. Blind immediate retries can sustain the overload.

[load_shed.go · L39–46](../../backend/internal/adapter/http/middleware/load_shed.go#L39-L46)

```go
	if onShed != nil {
		onShed()
	}
	c.Header("Retry-After", retryAfter)
	httpx.Error(c, http.StatusServiceUnavailable, httpx.CodeOverloaded, "server is busy; retry shortly")
	c.Abort()
	return
}
```

## Check it

Compare the rejection status with 429. Inspect the exempt routes in application.go before treating probe success as spare capacity.

[Verification source · load_shed_test.go](../../backend/internal/adapter/http/middleware/load_shed_test.go)

Related · [Do two replicas double the request budget?](rate-limits.md)

---

Previous · [Where do large or slow requests stop?](middleware.md)

Next · [How can support identify a failed request?](api-errors.md)
