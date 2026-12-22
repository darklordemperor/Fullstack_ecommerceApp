package observability

import (
	"context"
	"errors"
	"log/slog"
	"strings"
	"testing"

	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/codes"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	"go.opentelemetry.io/otel/sdk/trace/tracetest"
)

func recordSpans(t *testing.T) *tracetest.SpanRecorder {
	t.Helper()
	recorder := tracetest.NewSpanRecorder()
	before := otel.GetTracerProvider()
	otel.SetTracerProvider(sdktrace.NewTracerProvider(sdktrace.WithSpanProcessor(recorder)))
	t.Cleanup(func() { otel.SetTracerProvider(before) })
	return recorder
}

func TestWorkerItemIsOneTraceWithItsProviderCallsAndLogs(t *testing.T) {
	recorder := recordSpans(t)
	refused := errors.New("550 <buyer@example.com>: unknown user")
	mail := Provider{Name: "smtp", IsFailure: func(error) bool { return true }}

	ctx, done := Workers{}.Started(t.Context(), "test_item")
	line := logLine(t, func(l *slog.Logger) { l.WarnContext(ctx, "item failed") })
	err := mail.Call(ctx, "send", func(context.Context) error { return refused })
	if !errors.Is(err, refused) {
		t.Fatalf("Call must return the provider's error, got %v", err)
	}
	done(err)

	spans := recorder.Ended()
	if len(spans) != 2 || spans[0].Name() != "smtp send" || spans[1].Name() != "worker test_item" {
		t.Fatalf("spans = %v", spans)
	}
	call, item := spans[0], spans[1]
	if call.Parent().SpanID() != item.SpanContext().SpanID() {
		t.Error("the provider call must be a child of the item")
	}
	if line["trace_id"] != item.SpanContext().TraceID().String() {
		t.Errorf("log line trace_id = %v, want the item's trace", line["trace_id"])
	}
	for _, span := range spans {
		status := span.Status()
		if status.Code != codes.Error || strings.Contains(status.Description, "buyer@") {
			t.Errorf("%s status = %+v: want an error without the address", span.Name(), status)
		}
	}
}

func TestEachWorkerItemStartsItsOwnTrace(t *testing.T) {
	recorder := recordSpans(t)
	for range 2 {
		_, done := Workers{}.Started(t.Context(), "test_item")
		done(nil)
	}
	spans := recorder.Ended()
	if len(spans) != 2 || spans[0].SpanContext().TraceID() == spans[1].SpanContext().TraceID() {
		t.Fatal("two items must be two traces")
	}
	if spans[0].Status().Code != codes.Unset {
		t.Fatalf("a finished item is not an error: %+v", spans[0].Status())
	}
}
