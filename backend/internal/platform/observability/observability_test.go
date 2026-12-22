package observability

import (
	"bytes"
	"context"
	"encoding/json"
	"log/slog"
	"testing"

	"go.opentelemetry.io/otel/trace"
)

func logLine(t *testing.T, log func(*slog.Logger)) map[string]any {
	t.Helper()
	var out bytes.Buffer
	log(NewLogger(&out, slog.LevelInfo))
	line := map[string]any{}
	if err := json.Unmarshal(out.Bytes(), &line); err != nil {
		t.Fatalf("log line is not one JSON object: %v\n%s", err, out.String())
	}
	return line
}

func requestContext(t *testing.T) context.Context {
	t.Helper()
	traceID, err := trace.TraceIDFromHex("0af7651916cd43dd8448eb211c80319c")
	if err != nil {
		t.Fatal(err)
	}
	spanID, err := trace.SpanIDFromHex("b7ad6b7169203331")
	if err != nil {
		t.Fatal(err)
	}
	ctx := WithRequestID(t.Context(), "req-1")
	return trace.ContextWithSpanContext(ctx, trace.NewSpanContext(trace.SpanContextConfig{
		TraceID: traceID, SpanID: spanID,
	}))
}

func TestEveryLineCarriesTheContextIDs(t *testing.T) {
	ctx := requestContext(t)
	tests := map[string]func(*slog.Logger){
		"plain":             func(l *slog.Logger) { l.InfoContext(ctx, "event") },
		"with attributes":   func(l *slog.Logger) { l.With("a", 1).WarnContext(ctx, "event") },
		"context cancelled": func(l *slog.Logger) { l.ErrorContext(context.WithoutCancel(ctx), "event") },
	}
	for name, log := range tests {
		t.Run(name, func(t *testing.T) {
			line := logLine(t, log)
			for key, want := range map[string]string{
				"request_id": "req-1",
				"trace_id":   "0af7651916cd43dd8448eb211c80319c",
				"span_id":    "b7ad6b7169203331",
			} {
				if line[key] != want {
					t.Errorf("%s = %v, want %q", key, line[key], want)
				}
			}
		})
	}
}

func TestLinesOutsideARequestHaveNoIDs(t *testing.T) {
	line := logLine(t, func(l *slog.Logger) { l.Info("server started") })
	for _, key := range []string{"request_id", "trace_id", "span_id"} {
		if value, found := line[key]; found {
			t.Errorf("unexpected %s = %v", key, value)
		}
	}
}
