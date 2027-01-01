# Who spends the last request token?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Storage and performance

Two replicas can ask for the last token simultaneously.

```mermaid
flowchart TD
    A["Redis clock"] --> B["Refill and spend"]
    B --> C["Save with expiry"]
```

## Follow the implementation

A single Lua script reads Redis time, calculates elapsed refill up to burst capacity and conditionally spends one token.

[buckets.go · L26–35](../../backend/internal/adapter/redisratelimit/buckets.go#L26-L35)

```lua
local clock = redis.call('TIME')
local now = tonumber(clock[1]) + tonumber(clock[2]) / 1000000
local stored = redis.call('HMGET', KEYS[1], 'tokens', 'ts')
local tokens = tonumber(stored[1])
local ts = tonumber(stored[2])
if tokens == nil or ts == nil then
  tokens = burst
  ts = now
end
tokens = math.min(burst, tokens + math.max(0, now - ts) * rate)
```

## Outcome and limits

The script updates the hash and expiry together. Expiration removes inactive buckets. Losing Redis state can restore burst capacity. These keys are separate from the in-memory catalog cache.

[buckets.go · L36–43](../../backend/internal/adapter/redisratelimit/buckets.go#L36-L43)

```lua
local allowed = 0
if tokens >= 1 then
  tokens = tokens - 1
  allowed = 1
end
redis.call('HSET', KEYS[1], 'tokens', tostring(tokens), 'ts', tostring(now))
redis.call('PEXPIRE', KEYS[1], ARGV[3])
return allowed
```

## Check it

Trace zero elapsed time and one remaining token through two executions. The second sees zero until enough time passes.

[Read the local tests](../../backend/internal/adapter/redisratelimit/buckets_test.go) for the scope of the assertions.

Related · [Can a proxy retry a busy checkout?](load-balancing.md)

---

Previous · [Do two replicas double the request budget?](rate-limits.md)

Next · [Why might Stripe receive no request during an outage?](circuit-breaker.md)
