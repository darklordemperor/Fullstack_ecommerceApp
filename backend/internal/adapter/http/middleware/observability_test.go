package middleware

import (
	"bytes"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	"go.opentelemetry.io/otel/sdk/trace/tracetest"

	"ecommerce/backend/internal/platform/observability"
	"github.com/gin-gonic/gin"
	"go.opentelemetry.io/contrib/instrumentation/github.com/gin-gonic/gin/otelgin"
)

func TestRequestIDGeneratesAndPropagates(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(RequestID())

	var ctxID string
	r.GET("/x", func(c *gin.Context) {
		ctxID = observability.RequestID(c.Request.Context())
		c.Status(http.StatusOK)
	})

	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/x", nil))

	header := w.Header().Get(RequestIDHeader)
	if header == "" {
		t.Fatal("expected a generated request id echoed in the response header")
	}
	if ctxID != header {
		t.Fatalf("context id %q must match response header id %q", ctxID, header)
	}
}

func TestRequestIDRejectsUnsafeInboundValue(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(RequestID())
	r.GET("/x", func(c *gin.Context) { c.Status(http.StatusOK) })

	w := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/x", nil)
	req.Header.Set(RequestIDHeader, "unsafe id with spaces")
	r.ServeHTTP(w, req)

	if got := w.Header().Get(RequestIDHeader); got == "unsafe id with spaces" || got == "" {
		t.Fatalf("expected unsafe inbound request id to be replaced, got %q", got)
	}
}

func TestTraceContextContinuesInboundW3CTrace(t *testing.T) {
	shutdown, err := observability.SetupTracing(
		t.Context(), "test-service", "test", "test", "", 1,
	)
	if err != nil {
		t.Fatalf("set up tracing: %v", err)
	}
	defer func() {
		if err := shutdown(t.Context()); err != nil {
			t.Errorf("shutdown tracing: %v", err)
		}
	}()

	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(otelgin.Middleware("test-service"), TraceContext())
	r.GET("/x", func(c *gin.Context) { c.Status(http.StatusOK) })

	const inboundTraceID = "0af7651916cd43dd8448eb211c80319c"
	w := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/x", nil)
	req.Header.Set("traceparent", "00-"+inboundTraceID+"-b7ad6b7169203331-01")
	r.ServeHTTP(w, req)

	if got := w.Header().Get(TraceIDHeader); got != inboundTraceID {
		t.Fatalf("expected inbound W3C trace id %q, got %q", inboundTraceID, got)
	}
}

// The code of a shared wishlist is its key, so neither logs nor traces hold it.
func TestSharedWishlistCodeIsNeverRecorded(t *testing.T) {
	var logs bytes.Buffer
	before := slog.Default()
	slog.SetDefault(slog.New(slog.NewJSONHandler(&logs, nil)))
	defer slog.SetDefault(before)
	spans := tracetest.NewSpanRecorder()
	provider := sdktrace.NewTracerProvider(sdktrace.WithSpanProcessor(spans))

	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(otelgin.Middleware("test-service", otelgin.WithTracerProvider(provider)), TraceContext(), RequestLogger())
	r.GET("/wishlists/:code", func(c *gin.Context) { c.Status(http.StatusOK) })
	r.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodGet, "/wishlists/secretcode", nil))

	if !strings.Contains(logs.String(), "/wishlists/:code") || strings.Contains(logs.String(), "secretcode") {
		t.Fatalf("log = %s", logs.String())
	}
	if len(spans.Ended()) != 1 {
		t.Fatalf("spans = %d", len(spans.Ended()))
	}
	for _, attribute := range spans.Ended()[0].Attributes() {
		if strings.Contains(attribute.Value.String(), "secretcode") {
			t.Fatalf("span holds the code in %s", attribute.Key)
		}
	}
}

func TestRequestIDHonoursInboundTrace(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(RequestID())
	r.GET("/x", func(c *gin.Context) { c.Status(http.StatusOK) })

	w := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/x", nil)
	req.Header.Set(RequestIDHeader, "trace-from-gateway")
	r.ServeHTTP(w, req)

	if got := w.Header().Get(RequestIDHeader); got != "trace-from-gateway" {
		t.Fatalf("expected inbound trace id preserved, got %q", got)
	}
}

func TestAuthFailureCarriesRequestAndTraceReferences(t *testing.T) {
	shutdown, err := observability.SetupTracing(
		t.Context(), "test-service", "test", "test", "", 1,
	)
	if err != nil {
		t.Fatalf("set up tracing: %v", err)
	}
	defer func() {
		if err := shutdown(t.Context()); err != nil {
			t.Errorf("shutdown tracing: %v", err)
		}
	}()

	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(RequestID(), otelgin.Middleware("test-service"), TraceContext())
	r.GET("/protected", Auth("secret"), func(c *gin.Context) {
		t.Fatal("handler should not run without a bearer token")
	})

	w := httptest.NewRecorder()
	req := httptest.NewRequest(http.MethodGet, "/protected", nil)
	req.Header.Set("traceparent", "00-0af7651916cd43dd8448eb211c80319c-b7ad6b7169203331-01")
	r.ServeHTTP(w, req)

	if w.Code != http.StatusUnauthorized {
		t.Fatalf("expected auth failure 401, got %d", w.Code)
	}
	body := w.Body.String()
	for _, field := range []string{`"code":"unauthorized"`, `"request_id":`, `"trace_id":`} {
		if !strings.Contains(body, field) {
			t.Fatalf("expected auth error body to contain %s, got %s", field, body)
		}
	}
}

func TestRecoveryReturnsStructured500(t *testing.T) {
	gin.SetMode(gin.TestMode)
	r := gin.New()
	r.Use(RequestID(), Recovery())
	r.GET("/boom", func(c *gin.Context) { panic("kaboom") })

	w := httptest.NewRecorder()
	r.ServeHTTP(w, httptest.NewRequest(http.MethodGet, "/boom", nil))

	if w.Code != http.StatusInternalServerError {
		t.Fatalf("expected 500 after a panic, got %d", w.Code)
	}
	if w.Header().Get(RequestIDHeader) == "" {
		t.Fatal("expected the request id header on the recovered error")
	}
	if body := w.Body.String(); !strings.Contains(body, "request_id") || !strings.Contains(body, "internal_error") {
		t.Fatalf("expected a structured error body with request_id and code, got %s", body)
	}
}
