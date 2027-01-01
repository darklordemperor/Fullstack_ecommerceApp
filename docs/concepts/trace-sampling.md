# Why is a trace ID missing in Jaeger?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Observability

An API error can carry a trace reference even when nothing was exported.

```mermaid
flowchart TD
    A["Span context"] --> B["Sampling decision"]
    B --> C["Optional OTLP export"]
```

## Follow the implementation

The default sample ratio is 0.1 and trace export needs an endpoint.

[config.go · L240–243](../../backend/internal/platform/config/config.go#L240-L243)

```go
ServiceName:               getEnv("OTEL_SERVICE_NAME", "ecommerce-backend"),
ServiceVersion:            getEnv("APP_VERSION", "dev"),
OTLPTracesEndpoint:        getEnv("OTEL_EXPORTER_OTLP_TRACES_ENDPOINT", ""),
TraceSampleRatio:          getEnvFloat("OTEL_TRACES_SAMPLER_ARG", 0.1),
```

## Outcome and limits

The backend applies its ratio to remote parent decisions too. A browser marking a trace sampled cannot force collection. Export or collector failures can create additional gaps.

[tracing.go · L43–58](../../backend/internal/platform/observability/tracing.go#L43-L58)

```go
ratioSampler := sdktrace.TraceIDRatioBased(sampleRatio)
sampler := sdktrace.ParentBased(
	ratioSampler,
	// A public client may send trace-flags=01. Re-apply the server's ratio
	// for remote parents so callers cannot force trace volume/cost.
	sdktrace.WithRemoteParentSampled(ratioSampler),
	sdktrace.WithRemoteParentNotSampled(ratioSampler),
)
options := []sdktrace.TracerProviderOption{
	sdktrace.WithResource(res),
	sdktrace.WithSampler(sampler),
}
if endpoint != "" {
	exporter, exportErr := otlptracehttp.New(
		ctx,
		otlptracehttp.WithEndpointURL(endpoint),
```

## Check it

Compare both remote-parent options and the endpoint condition. Check the Compose override before diagnosing the collector.

[Read the local tests](../../backend/internal/platform/config/config_test.go) for the scope of the assertions.

Related · [Where does the dashboard get its authorization header?](browser-session.md)

---

Previous · [Why can last month's incident be missing from Grafana?](log-retention.md)

Next · [How does monitoring notice a lost replica?](discovery.md)
