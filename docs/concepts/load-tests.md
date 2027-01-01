# Can a fast checkout still oversell?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Verification and delivery

The k6 scenario tests browser-like catalog traffic and competing purchases.

```mermaid
flowchart TD
    A["Concurrent purchases"] --> B["Measure latency"]
    B --> C["Reconcile units"]
    A -->|Inventory mismatch| D["Fail scenario"]
```

## Follow the implementation

The browsing p95 target is under 500 ms. Checkout and buy-now use 1500 ms.

[checkout.js · L77–84](../../backend/loadtest/checkout.js#L77-L84)

```javascript
'http_req_failed{scenario:checkout}': ['rate<0.01'],
'http_req_failed{scenario:race}': ['rate<0.01'],
'http_req_duration{scenario:browse}': ['p(95)<500'],
'http_req_duration{name:checkout}': ['p(95)<1500'],
'http_req_duration{name:buy-now}': ['p(95)<1500'],
'checks{check:stock never oversold}': ['rate==1'],
'checks{check:stock accounted for}': ['rate==1'],
checks: ['rate>0.99'],
```

## Outcome and limits

Separate checks demand that stock never goes negative and units reconcile. Low latency alone could hide incorrect results. The disposable mock environment cannot predict live provider performance.

[product_repo.go · L393–398](../../backend/internal/adapter/mongodb/repository/product_repo.go#L393-L398)

```go
	bson.M{
		"_id": id, "hidden": notHidden, "stock": bson.M{"$gte": quantity},
		"variants.0": bson.M{"$exists": false},
	},
	bson.M{"$inc": bson.M{"stock": -quantity}, "$set": bson.M{"updated_at": time.Now().UTC()}},
)
```

## Check it

Read both stock thresholds and the quantity guard. Consult the performance log for historical runs and keep load generation off shared environments.

Related · [Can two carts lock the same products in opposite order?](product-turns.md)

---

Previous · [Which checks run when dependencies stay unchanged?](security-scans.md)

Next · [Why does a browser block an API call that works from a terminal?](cors.md)
