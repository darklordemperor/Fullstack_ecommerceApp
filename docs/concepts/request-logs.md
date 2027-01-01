# How can an operator follow one failed request?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Observability

An operator receives a support reference.

```mermaid
flowchart TD
    A["Request context"] --> B["Structured fields"]
    B --> C["Search by reference"]
```

## Follow the implementation

The request logger records route, status and latency in milliseconds. The logging context adds trace details when available.

[observability.go · L65–74](../../backend/internal/adapter/http/middleware/observability.go#L65-L74)

```go
status := c.Writer.Status()
attrs := []any{
	"method", c.Request.Method,
	"path", path,
	"route", c.FullPath(),
	"status", status,
	"latency_ms", time.Since(start).Milliseconds(),
	"client_ip", c.ClientIP(),
	"bytes", c.Writer.Size(),
}
```

## Outcome and limits

Raw paths and IPs can identify people. Keep diagnostics private and use route templates for aggregate analysis. Request IDs and trace IDs serve different purposes even when a client sends matching values.

[observability.go · L49–56](../../backend/internal/platform/observability/observability.go#L49-L56)

```go
}
if span := trace.SpanContextFromContext(ctx); span.IsValid() {
	record.AddAttrs(
		slog.String("trace_id", span.TraceID().String()),
		slog.String("span_id", span.SpanID().String()),
	)
}
return h.Handler.Handle(ctx, record)
```

## Check it

Compare the path with the route field and inspect the valid-span condition. Use synthetic references for a local exercise.

[Read the local tests](../../backend/internal/adapter/http/middleware/observability_test.go) for the scope of the assertions.

Related · [How can support identify a failed request?](api-errors.md)

---

Previous · [How do we distinguish an archive from a usable backup?](backups.md)

Next · [Why can last month's incident be missing from Grafana?](log-retention.md)
