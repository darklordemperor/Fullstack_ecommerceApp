# Where do large or slow requests stop?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Service boundaries

An ordinary cart write and a long sales report have different budgets.

```mermaid
flowchart TD
    A["Incoming request"] --> B["Route deadline"]
    B --> C["Body limit"]
```

## Follow the implementation

The API defaults to 15 seconds for requests and 30 for reports. One MiB is the ordinary body limit.

[config.go · L205–211](../../backend/internal/platform/config/config.go#L205-L211)

```go
ReportRequestTimeout:   time.Duration(getEnvInt("REPORT_REQUEST_TIMEOUT_SECONDS", 30)) * time.Second,
RequestTimeout:         time.Duration(getEnvInt("REQUEST_TIMEOUT_SECONDS", 15)) * time.Second,
HTTPReadTimeout:        time.Duration(getEnvInt("HTTP_READ_TIMEOUT_SECONDS", 60)) * time.Second,
HTTPIdleTimeout:        time.Duration(getEnvInt("HTTP_IDLE_TIMEOUT_SECONDS", 120)) * time.Second,
MaxHeaderBytes:         getEnvInt("HTTP_MAX_HEADER_BYTES", 1<<20),
RequestBodyLimit:       int64(getEnvInt("REQUEST_BODY_LIMIT_BYTES", 1<<20)),
ResponseGzip:           getEnvBool("RESPONSE_GZIP", true),
```

## Outcome and limits

The router selects the sales override and exempts uploads from the ordinary limit because they set their own. A deadline requires downstream cooperation and cannot undo a committed write.

[application.go · L453–459](../../backend/internal/app/application.go#L453-L459)

```go
	middleware.TimeoutWithOverrides(cfg.RequestTimeout, map[string]time.Duration{
		"/api/v1/admin/sales":        cfg.ReportRequestTimeout,
		"/api/v1/seller/orders/ship": cfg.ReportRequestTimeout,
	}),
	// The image uploads set their own, larger body limit.
	middleware.BodyLimit(cfg.RequestBodyLimit, imageUploadRoutes...),
)
```

## Check it

Compare the sales route string to its registration. Check the separate upload route list before changing a size assumption.

[Verification source · timeout_test.go](../../backend/internal/adapter/http/middleware/timeout_test.go)

Related · [Can a proxy retry a busy checkout?](load-balancing.md)

---

Previous · [What happens to an in-flight order during restart?](shutdown.md)

Next · [Why can checkout get a busy response?](load-shedding.md)
