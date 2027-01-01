# Why does a running server refuse traffic?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Service boundaries

A storefront may have a live process that cannot read a cart.

```mermaid
flowchart TD
    A["Readiness probe"] --> B["MongoDB ping"]
    B --> C["Ready or unavailable"]
    B -->|Ping fails| D["503 with dependency"]
```

## Follow the implementation

Liveness tests the process, while readiness exercises its connection to MongoDB.

[application.go · L774–776](../../backend/internal/app/application.go#L774-L776)

```go
router.GET("/healthz", h.health.Live)
router.GET("/readyz", h.health.Ready)
router.GET("/metrics", metrics.Handler())
```

## Outcome and limits

The readiness handler gives the dependency two seconds and returns 503 on failure. A successful ping says nothing about payment or mail credentials.

[health_handler.go · L34–42](../../backend/internal/adapter/http/handler/health_handler.go#L34-L42)

```go
func (h *HealthHandler) Ready(c *gin.Context) {
	ctx, cancel := context.WithTimeout(c.Request.Context(), 2*time.Second)
	defer cancel()
	if err := h.ping(ctx); err != nil {
		c.JSON(http.StatusServiceUnavailable, gin.H{
			"status":     "unavailable",
			"dependency": "mongodb",
			"request_id": c.GetString("request_id"),
			"trace_id":   observability.TraceID(c.Request.Context()),
```

## Check it

Follow the failed ping into the dependency field. Inspect `health_handler_test.go` beside the handler for the unavailable case.

[Read the local tests](../../backend/internal/adapter/http/handler/health_handler_test.go) for the scope of the assertions.

Related · [How does monitoring notice a lost replica?](discovery.md)

---

Previous · [Can the site answer requests while background work stops?](process-roles.md)

Next · [What happens to an in-flight order during restart?](shutdown.md)
