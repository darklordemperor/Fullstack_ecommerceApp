# Do two replicas double the request budget?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

The ordinary per-IP budget defaults to 20 requests per second with a burst of 40.

```mermaid
flowchart TD
    A["Incoming request"] --> B["Shared bucket"]
    B --> C["Local fallback on error"]
    B -->|Budget depleted| D["Return 429"]
```

## Follow the implementation

Sign-in also has account limits, and selected writes use separate per-user action groups.

[config.go · L217–224](../../backend/internal/platform/config/config.go#L217-L224)

```go
RateLimitRPS:           getEnvInt("RATE_LIMIT_RPS", 20),
RateLimitBurst:         getEnvInt("RATE_LIMIT_BURST", 40),
AuthAccountRatePerHour: getEnvInt("AUTH_ACCOUNT_RATE_LIMIT_PER_HOUR", 20),
AuthAccountRateBurst:   getEnvInt("AUTH_ACCOUNT_RATE_LIMIT_BURST", 10),
UserActionRatePerHour:  getEnvInt("USER_ACTION_RATE_LIMIT_PER_HOUR", 120),
UserActionRateBurst:    getEnvInt("USER_ACTION_RATE_LIMIT_BURST", 20),
RateLimitRedisURL:      getEnv("RATE_LIMIT_REDIS_URL", ""),
ChatEventsRedisURL:     getEnv("CHAT_EVENTS_REDIS_URL", getEnv("RATE_LIMIT_REDIS_URL", "")),
```

## Outcome and limits

With Redis the limiter asks a shared bucket under a 150 ms timeout. A refusal stands. A backend error falls back to each instance's own bucket, weakening the global ceiling.

[ratelimit.go · L88–98](../../backend/internal/adapter/http/middleware/ratelimit.go#L88-L98)

```go
	if rl.shared != nil {
		sharedCtx, cancel := context.WithTimeout(ctx, sharedTimeout)
		allowed, err := rl.shared.Take(sharedCtx, rl.sharedName+":"+key, rl.rate, rl.burst)
		cancel()
		if err == nil {
			return allowed
		}
		rl.reportSharedFailure(err)
	}
	return rl.allow(key)
}
```

## Check it

Trace a false result with no error and compare a timeout. Only the latter falls through to the local limiter.

[Verification source · shared_ratelimit_test.go](../../backend/internal/adapter/http/middleware/shared_ratelimit_test.go)

Related · [Why can a correct password still fail?](login.md)

---

Previous · [Can an older read refill the cache after an edit?](cache-invalidation.md)

Next · [Who spends the last request token?](redis-buckets.md)
