# Why does a sixth chat window stop updating?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Messaging and delivery

Five open streams per account are allowed.

```mermaid
flowchart TD
    A["Acquire account slot"] --> B["Watch chat"]
    B --> C["Release or expire"]
    A -->|No slot| D["429 and close unused streams"]
```

## Follow the implementation

With Redis, a sorted set records expiring leases so a crashed process cannot occupy a slot indefinitely.

[chat_handler.go · L71–84](../../backend/internal/adapter/http/handler/chat_handler.go#L71-L84)

```go
ctx := c.Request.Context()
userID := c.MustGet("user_id").(model.ID)
release, ok := h.streams.Acquire(ctx, middleware.ActorID(c))
if !ok {
	httpx.Error(c, http.StatusTooManyRequests, httpx.CodeRateLimited, "too many open chat streams; close one and retry")
	return
}
defer release()
events, stop, err := h.chats.Watch(ctx, userID, conversationID)
if err != nil {
	respondError(c, err)
	return
}
defer stop()
```

## Outcome and limits

The script removes expired entries before comparing the count. A full set produces 429. Redis loss weakens the shared ceiling to local counting. Close an unused stream before reconnecting.

[slots.go · L68–74](../../backend/internal/adapter/chatevents/slots.go#L68-L74)

```lua
redis.call('ZREMRANGEBYSCORE', KEYS[1], '-inf', ARGV[1])
if redis.call('ZCARD', KEYS[1]) >= tonumber(ARGV[3]) then
  return 0
end
redis.call('ZADD', KEYS[1], ARGV[2], ARGV[4])
redis.call('PEXPIREAT', KEYS[1], ARGV[2])
return 1
```

## Check it

Compare the handler's deferred release with the sorted-set expiry. A local test alone cannot demonstrate a cross-process cap.

[Integration evidence · slots_integration_test.go](../../backend/internal/adapter/chatevents/slots_integration_test.go)

Related · [Do two replicas double the request budget?](rate-limits.md)

---

Previous · [What if the two chat participants use different API replicas?](pubsub.md)

Next · [How does a product change reach many shoppers?](outbox.md)
