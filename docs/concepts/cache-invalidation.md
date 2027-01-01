# Can an older read refill the cache after an edit?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

While a catalog request is still running a seller changes a price.

```mermaid
flowchart TD
    A["Write invalidates"] --> B["Generation changes"]
    B --> C["Discard old fill"]
    B -->|Generation unchanged| D["Allow fresh insertion"]
```

## Follow the implementation

Invalidation clears entries and increments a generation number. The old request cannot populate the new generation.

[response_cache.go · L65–70](../../backend/internal/adapter/http/middleware/response_cache.go#L65-L70)

```go
func (rc *ResponseCache) Invalidate() {
	rc.mu.Lock()
	rc.entries = map[string]*cachedResponse{}
	rc.generation++
	rc.mu.Unlock()
}
```

## Outcome and limits

Other processes keep their own entries until invalidation or expiry. An ETag permits a matching browser copy to receive 304. Setting TTL to zero still permits that validation.

[response_cache.go · L165–175](../../backend/internal/adapter/http/middleware/response_cache.go#L165-L175)

```go
	if rc.generation == generation {
		if len(rc.entries) >= rc.maxEntries {
			rc.evictExpired()
		}
		if len(rc.entries) < rc.maxEntries {
			rc.entries[key] = entry
		}
	}
	rc.mu.Unlock()
}
rc.write(c, entry, "miss")
```

## Check it

Compare the generation captured on a miss with the insertion guard. Check the If-None-Match branch below write.

[Read the local tests](../../backend/internal/adapter/http/middleware/response_cache_test.go) for the scope of the assertions.

Related · [Can yesterday's spreadsheet undo today's sales?](inventory-file.md)

---

Previous · [Can two visitors share the same catalog response?](public-cache.md)

Next · [Do two replicas double the request budget?](rate-limits.md)
