package observability

import (
	"context"
	"fmt"

	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/exporters/otlp/otlptrace/otlptracehttp"
	"go.opentelemetry.io/otel/propagation"
	"go.opentelemetry.io/otel/sdk/resource"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	semconv "go.opentelemetry.io/otel/semconv/v1.37.0"
)

// SetupTracing installs W3C propagation and an SDK tracer provider. A provider
// is installed even without an exporter so local logs and response headers
// still receive valid trace IDs. Production validation requires an endpoint.
func SetupTracing(
	ctx context.Context,
	serviceName string,
	serviceVersion string,
	environment string,
	endpoint string,
	sampleRatio float64,
) (func(context.Context) error, error) {
	otel.SetTextMapPropagator(propagation.NewCompositeTextMapPropagator(
		propagation.TraceContext{},
		propagation.Baggage{},
	))

	res, err := resource.Merge(
		resource.Default(),
		resource.NewSchemaless(
			semconv.ServiceName(serviceName),
			semconv.ServiceVersion(serviceVersion),
			semconv.DeploymentEnvironmentName(environment),
		),
	)
	if err != nil {
		return nil, fmt.Errorf("create tracing resource: %w", err)
	}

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
		)
		if exportErr != nil {
			return nil, fmt.Errorf("create OTLP trace exporter: %w", exportErr)
		}
		options = append(options, sdktrace.WithBatcher(exporter))
	}

	provider := sdktrace.NewTracerProvider(options...)
	otel.SetTracerProvider(provider)
	return provider.Shutdown, nil
}
