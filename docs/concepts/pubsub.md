# What if the two chat participants use different API replicas?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Messaging and delivery

Redis Pub/Sub distributes a change hint by conversation ID.

```mermaid
flowchart TD
    A["Committed change"] --> B["Redis channel"]
    B --> C["Instance subscribers"]
    B -->|Publish fails| D["Wake local listeners"]
```

## Follow the implementation

CHAT_EVENTS_REDIS_URL falls back to RATE_LIMIT_REDIS_URL. Without a shared service the hub serves only local subscribers.

[config.go · L217–218](../../backend/internal/platform/config/config.go#L217-L218)

```go
RateLimitRedisURL:      getEnv("RATE_LIMIT_REDIS_URL", ""),
ChatEventsRedisURL:     getEnv("CHAT_EVENTS_REDIS_URL", getEnv("RATE_LIMIT_REDIS_URL", "")),
```

## Outcome and limits

On a publish failure this instance still wakes local listeners. Other instances can miss the hint. A fresh page read restores current messages because MongoDB holds them.

[redis.go · L29–35](../../backend/internal/adapter/chatevents/redis.go#L29-L35)

```go
func (r *Redis) Publish(ctx context.Context, conversationID model.ID) {
	if err := r.client.Publish(ctx, r.prefix+conversationID.Hex(), "changed").Err(); err != nil {
		// Redis is down: this instance's chats still hear about it.
		slog.WarnContext(ctx, "chat event publish failed; delivering on this instance only", "error", err)
		r.hub.notify(conversationID)
	}
}
```

## Check it

Follow PSubscribe below Publish and compare its prefix. Confirm the publish payload is only changed and never a message body.

[Integration evidence · chat_events_integration_test.go](../../backend/internal/app/chat_events_integration_test.go)

Related · [Can a proxy retry a busy checkout?](load-balancing.md)

---

Previous · [How does an open chat catch up after losing Wi-Fi?](live-chat.md)

Next · [Why does a sixth chat window stop updating?](stream-limits.md)
