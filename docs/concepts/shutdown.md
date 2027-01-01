# What happens to an in-flight order during restart?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Service boundaries

During a rollout a buyer may lose the response.

```mermaid
flowchart TD
    A["Termination signal"] --> B["Stop workers and drain"]
    B --> C["Disconnect and join"]
```

## Follow the implementation

The process signals workers before allowing up to 15 seconds for HTTP shutdown.

[app.go · L135–143](../../backend/internal/app/app.go#L135-L143)

```go
quit := make(chan os.Signal, 1)
signal.Notify(quit, os.Interrupt, syscall.SIGTERM)
<-quit
slog.Info("shutdown signal received; draining connections")
stopWorkers()

ctx, cancel := context.WithTimeout(context.Background(), 15*time.Second)
defer cancel()
if err := srv.Shutdown(ctx); err != nil {
```

## Outcome and limits

Cleanup uses the remaining context for MongoDB and waits for workers. The HTTP deadline does not bound that final wait. A disconnected buyer should resolve the checkout by key.

[app.go · L146–151](../../backend/internal/app/app.go#L146-L151)

```go
closeApp()
if err := mongoDB.Client.Disconnect(ctx); err != nil {
	slog.Error("mongo disconnect failed", "error", err)
}
workerGroup.Wait()
slog.Info("server stopped cleanly")
```

## Check it

[Integration evidence · server_limits_integration_test.go](../../backend/internal/app/server_limits_integration_test.go)

Read the call order around Shutdown. Confirm the worker cancellation precedes it and the wait follows disconnect.

Related · [How does an open chat catch up after losing Wi-Fi?](live-chat.md)

---

Previous · [Why does a running server refuse traffic?](readiness.md)

Next · [Where do large or slow requests stop?](middleware.md)
