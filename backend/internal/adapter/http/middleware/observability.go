package middleware

import (
	"log/slog"
	"net/http"
	"regexp"
	"runtime/debug"
	"time"

	"ecommerce/backend/internal/platform/observability"
	"github.com/gin-gonic/gin"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/trace"
)

// RequestIDHeader is the header used to receive and echo the correlation id.
const RequestIDHeader = "X-Request-ID"

// TraceIDHeader exposes the server trace id without requiring clients to parse
// W3C traceparent. It is safe to show to users as an incident reference.
const TraceIDHeader = "X-Trace-ID"

var validRequestID = regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9._:-]{0,127}$`)

// RequestID assigns a correlation id to every request. An inbound
// X-Request-ID is honoured (so a trace started at the gateway or load balancer
// is preserved end to end); otherwise a fresh id is generated. The id is put
// on the request context (for the logger and handlers) and echoed in the
// response header so a client can quote it in a bug report.
func RequestID() gin.HandlerFunc {
	return func(c *gin.Context) {
		id := c.GetHeader(RequestIDHeader)
		if !validRequestID.MatchString(id) {
			id = observability.NewRequestID()
		}
		c.Request = c.Request.WithContext(observability.WithRequestID(c.Request.Context(), id))
		c.Set("request_id", id)
		c.Header(RequestIDHeader, id)
		c.Next()
	}
}

// TraceContext must run after otelgin. It copies the active W3C trace id into
// Gin and the response so error envelopes, client telemetry, logs, and the
// trace backend all share one searchable value.
func TraceContext() gin.HandlerFunc {
	return func(c *gin.Context) {
		traceID := observability.TraceID(c.Request.Context())
		if traceID != "" {
			c.Set("trace_id", traceID)
			c.Header(TraceIDHeader, traceID)
		}
		if c.Param("code") != "" {
			// Replaces what otelgin stored: a wishlist's code is a secret.
			trace.SpanFromContext(c.Request.Context()).SetAttributes(attribute.String("url.path", c.FullPath()))
		}
		c.Next()
	}
}

// RequestLogger emits exactly one structured line per request once it
// completes: error level for 5xx, warn for 4xx, info otherwise — so alerts can
// key off level alone. Request bodies are never logged (avoids leaking
// passwords or tokens).
func RequestLogger() gin.HandlerFunc {
	return func(c *gin.Context) {
		start := time.Now()
		path := c.Request.URL.Path
		if c.Param("code") != "" {
			// The code is the key to a shared wishlist; logs must not hold it.
			path = c.FullPath()
		}
		c.Next()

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
		if len(c.Errors) > 0 {
			attrs = append(attrs, "errors", c.Errors.String())
		}

		level := slog.LevelInfo
		switch {
		case status >= http.StatusInternalServerError:
			level = slog.LevelError
		case status >= http.StatusBadRequest:
			level = slog.LevelWarn
		}
		slog.Log(c.Request.Context(), level, "http_request", attrs...)
	}
}

// Recovery turns a panic into a structured error log (with stack trace and the
// request id) plus a clean 500 that carries the correlation id — instead of
// leaking a stack trace to the client or dying silently.
func Recovery() gin.HandlerFunc {
	return func(c *gin.Context) {
		defer func() {
			if r := recover(); r != nil {
				slog.ErrorContext(c.Request.Context(), "panic_recovered",
					"panic", r,
					"path", c.Request.URL.Path,
					"stack", string(debug.Stack()),
				)
				if !c.Writer.Written() {
					c.AbortWithStatusJSON(http.StatusInternalServerError, gin.H{
						"error":      "internal server error",
						"code":       "internal_error",
						"request_id": c.GetString("request_id"),
						"trace_id":   c.GetString("trace_id"),
					})
				}
			}
		}()
		c.Next()
	}
}
