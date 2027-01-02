# How does an open chat catch up after losing Wi-Fi?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Messaging and delivery

Server-sent events are one-way hints.

```mermaid
flowchart TD
    A["Changed event or disconnect"] --> B["Read newest page"]
    B --> C["Reconnect after loss"]
```

## Follow the implementation

A changed event contains no message text. Flutter fetches the authorized page again. Keep-alive comments run every 20 seconds and a normal stream ends after five minutes.

[chat_handler.go · L106–122](../../backend/internal/adapter/http/handler/chat_handler.go#L106-L122)

```go
limit := time.NewTimer(h.maxStream)
defer limit.Stop()
for {
	select {
	case <-ctx.Done():
		return
	case <-limit.C:
		return
	case _, open := <-events:
		// Closed on server shutdown: end the stream so the server drains.
		if !open || !send("event: changed\ndata: {}\n\n") {
			return
		}
	case <-keepAlive.C:
		if !send(": keepalive\n\n") {
			return
		}
```

## Outcome and limits

After a disconnect the app waits one to 30 seconds, polls and listens again while mounted. It cannot assume a lost event will be replayed. Backoff resets on connection.

[chat_provider.dart · L194–203](../../frontend/lib/features/chat/presentation/providers/chat_provider.dart#L194-L203)

```dart
void _scheduleReconnect() {
  _changes = null;
  if (!ref.mounted) return;
  final delay = Duration(seconds: min(30, 1 << min(_failures, 5)));
  _failures++;
  _reconnect?.cancel();
  _reconnect = Timer(delay, () {
    if (ref.mounted) _catchUp();
  });
}
```

## Check it

Compare the event payload with the reconnect callback. Inspect chat_live_test.dart in frontend/test for client behavior.

[Test coverage · chat_live_test.dart](../../frontend/test/chat_live_test.dart)

Related · [Why does a sixth chat window stop updating?](stream-limits.md)

---

Previous · [Why does the shop get just one notification for several messages?](chat.md)

Next · [What if the two chat participants use different API replicas?](pubsub.md)
