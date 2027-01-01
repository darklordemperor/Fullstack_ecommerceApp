# Can two visitors share the same catalog response?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

The server holds viewer-independent responses in memory, keyed by path and query.

```mermaid
flowchart TD
    A["Public GET"] --> B["URI lookup"]
    B --> C["Hit or coordinated miss"]
    B -->|Fresh hit| D["Reuse response"]
```

## Follow the implementation

Defaults are five seconds and 2000 entries per process. Concurrent misses for one key can wait together.

[application.go · L882–887](../../backend/internal/app/application.go#L882-L887)

```go
api.GET("/flash-sales", cached, h.flashSale.Active)
shopAccess := middleware.ShopAccess(userRepo, h.staffAccess)
products := api.Group("/products")
products.GET("", cached, h.product.List)
products.GET("/:id/reviews", cached, h.engagement.Reviews)
products.GET(
```

## Outcome and limits

An authenticated personal response would be unsafe under this key. Separate replicas can briefly disagree. The stock write always needs the current database value.

[response_cache.go · L102–119](../../backend/internal/adapter/http/middleware/response_cache.go#L102-L119)

```go
key := c.Request.URL.RequestURI()
if rc.ttl <= 0 {
	rc.serveFresh(c, key, 0, false)
	return
}
for {
	rc.mu.Lock()
	if entry, ok := rc.entries[key]; ok && rc.now().Before(entry.expires) {
		rc.mu.Unlock()
		rc.write(c, entry, "hit")
		c.Abort()
		return
	}
	wait, busy := rc.inflight[key]
	if !busy {
		done := make(chan struct{})
		rc.inflight[key] = done
		generation := rc.generation
```

## Check it

Compare the cached product routes with the authenticated cart group. Run `go test ./internal/adapter/http/middleware` in backend for cache cases.

[Read the local tests](../../backend/internal/adapter/http/middleware/response_cache_test.go) for the scope of the assertions.

Related · [Who gets the last unit?](stock-guard.md)

---

Previous · [Why does the catalog return fewer rows than an admin list?](catalog-pages.md)

Next · [Can an older read refill the cache after an edit?](cache-invalidation.md)
