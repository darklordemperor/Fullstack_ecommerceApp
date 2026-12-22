// Package observability centralizes structured logging and request correlation.
//
// Every log line is emitted as a single JSON object so a log aggregator
// (Loki, CloudWatch, Datadog, ...) can index and query by field instead of
// grepping free text. A per-request correlation id is threaded through the
// context so that, given one failing request, every line it produced can be
// pulled up together — the opposite of a "blind search".
package observability

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"io"
	"log/slog"
	"os"

	"go.opentelemetry.io/otel/trace"
)

type ctxKey int

const requestIDKey ctxKey = iota

// Setup installs a process-wide JSON logger at the given level and returns it.
// Call this before anything else in main so all later logs are structured.
func Setup(level slog.Level) *slog.Logger {
	logger := NewLogger(os.Stdout, level)
	slog.SetDefault(logger)
	return logger
}

// NewLogger returns the JSON logger Setup installs, writing to w. Secrets and
// contact details are masked (see maskAttr).
func NewLogger(w io.Writer, level slog.Level) *slog.Logger {
	return slog.New(contextHandler{slog.NewJSONHandler(w, &slog.HandlerOptions{
		Level: level, ReplaceAttr: maskAttr,
	})})
}

// contextHandler adds the request, trace and span ids found on the context
// to every record, so any slog.InfoContext(ctx, ...) call can be found by the
// reference a user quotes. Lines logged without a context have none.
type contextHandler struct{ slog.Handler }

func (h contextHandler) Handle(ctx context.Context, record slog.Record) error {
	if id := RequestID(ctx); id != "" {
		record.AddAttrs(slog.String("request_id", id))
	}
	if span := trace.SpanContextFromContext(ctx); span.IsValid() {
		record.AddAttrs(
			slog.String("trace_id", span.TraceID().String()),
			slog.String("span_id", span.SpanID().String()),
		)
	}
	return h.Handler.Handle(ctx, record)
}

func (h contextHandler) WithAttrs(attrs []slog.Attr) slog.Handler {
	return contextHandler{h.Handler.WithAttrs(attrs)}
}

func (h contextHandler) WithGroup(name string) slog.Handler {
	return contextHandler{h.Handler.WithGroup(name)}
}

// NewRequestID returns a random 128-bit hex correlation id.
func NewRequestID() string {
	b := make([]byte, 16)
	if _, err := rand.Read(b); err != nil {
		// crypto/rand essentially never fails; degrade instead of panicking.
		return "req-unknown"
	}
	return hex.EncodeToString(b)
}

// WithRequestID stores the correlation id on the context.
func WithRequestID(ctx context.Context, id string) context.Context {
	return context.WithValue(ctx, requestIDKey, id)
}

// RequestID reads the correlation id from the context ("" if absent).
func RequestID(ctx context.Context) string {
	if id, ok := ctx.Value(requestIDKey).(string); ok {
		return id
	}
	return ""
}

// TraceID returns the W3C trace id attached to ctx, or an empty string when
// the caller is outside an instrumented request.
func TraceID(ctx context.Context) string {
	spanContext := trace.SpanContextFromContext(ctx)
	if !spanContext.IsValid() {
		return ""
	}
	return spanContext.TraceID().String()
}
