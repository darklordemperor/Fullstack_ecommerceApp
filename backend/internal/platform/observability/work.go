package observability

import (
	"context"
	"errors"
	"time"

	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/codes"
	"go.opentelemetry.io/otel/trace"

	"ecommerce/backend/internal/platform/metrics"
)

const tracerName = "ecommerce/backend"

// Workers reports background work to /metrics and gives each item its own
// trace (usecase.WorkObserver), so its log lines share a trace_id as a
// request's do. Empty polls get none: they would bury the real work.
type Workers struct{}

func (Workers) Polled(worker string) { metrics.RecordWorkerPoll(worker) }

func (Workers) Started(ctx context.Context, worker string) (context.Context, func(error)) {
	ctx, span := otel.Tracer(tracerName).Start(ctx, "worker "+worker,
		trace.WithNewRoot(), trace.WithSpanKind(trace.SpanKindConsumer),
		trace.WithAttributes(attribute.String("worker", worker)))
	return ctx, func(err error) {
		metrics.RecordWorkerItem(worker, err != nil)
		endSpan(span, err)
	}
}

// Provider names the outside service a call goes to and which errors mean
// it is unwell; a declined card or a rejected token is the service working.
type Provider struct {
	Name      string
	IsFailure func(error) bool
}

// Call makes one call to the provider in a span of the current trace and
// records its duration and whether the provider failed. operation is a
// fixed name, never an id.
func (p Provider) Call(ctx context.Context, operation string, call func(context.Context) error) error {
	ctx, span := otel.Tracer(tracerName).Start(ctx, p.Name+" "+operation,
		trace.WithSpanKind(trace.SpanKindClient),
		trace.WithAttributes(attribute.String("peer.service", p.Name)))
	began := time.Now()
	err := call(ctx)
	metrics.RecordProviderCall(p.Name, operation, time.Since(began), err != nil && p.IsFailure(err))
	endSpan(span, err)
	return err
}

// endSpan ends span with err on it, masked like a log line: traces are read
// by the same people.
func endSpan(span trace.Span, err error) {
	if err != nil {
		text := MaskText(err.Error())
		span.RecordError(errors.New(text))
		span.SetStatus(codes.Error, text)
	}
	span.End()
}
