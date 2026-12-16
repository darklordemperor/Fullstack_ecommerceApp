package db

import (
	"bytes"
	"context"
	"errors"
	"log/slog"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/event"
	"go.opentelemetry.io/otel/attribute"
	sdktrace "go.opentelemetry.io/otel/sdk/trace"
	"go.opentelemetry.io/otel/sdk/trace/tracetest"

	"ecommerce/backend/internal/platform/metrics"
)

func raw(t *testing.T, doc bson.D) bson.Raw {
	t.Helper()
	data, err := bson.Marshal(doc)
	if err != nil {
		t.Fatal(err)
	}
	return data
}

func TestCommandCollectionReadsTheTargetedCollection(t *testing.T) {
	for _, tc := range []struct {
		name    string
		command bson.D
		want    string
	}{
		{"find", bson.D{{Key: "find", Value: "products"}, {Key: "filter", Value: bson.D{}}}, "products"},
		{"aggregate", bson.D{{Key: "aggregate", Value: "orders"}}, "orders"},
		{"aggregate", bson.D{{Key: "aggregate", Value: int32(1)}}, ""}, // database-level
		{"getMore", bson.D{{Key: "getMore", Value: int64(42)}, {Key: "collection", Value: "users"}}, "users"},
		{"commitTransaction", bson.D{{Key: "commitTransaction", Value: int32(1)}}, ""},
	} {
		if got := commandCollection(tc.name, raw(t, tc.command)); got != tc.want {
			t.Errorf("%s %v: collection %q, want %q", tc.name, tc.command, got, tc.want)
		}
	}
}

func TestCommandMonitorRecordsMetricsSpansAndSlowCommands(t *testing.T) {
	recorder := tracetest.NewSpanRecorder()
	provider := sdktrace.NewTracerProvider(sdktrace.WithSpanProcessor(recorder))
	var logs bytes.Buffer
	previous := slog.Default()
	slog.SetDefault(slog.New(slog.NewJSONHandler(&logs, nil)))
	defer slog.SetDefault(previous)

	monitor := &commandMonitor{slow: 50 * time.Millisecond, tracer: provider.Tracer("test")}
	ctx := context.Background()
	run := func(id int64, name string, command bson.D, took time.Duration, failure error) {
		monitor.started(ctx, &event.CommandStartedEvent{
			Command: raw(t, command), CommandName: name, DatabaseName: "shop", RequestID: id,
		})
		finished := event.CommandFinishedEvent{CommandName: name, DatabaseName: "shop", RequestID: id, Duration: took}
		if failure != nil {
			monitor.failed(ctx, &event.CommandFailedEvent{CommandFinishedEvent: finished, Failure: failure})
		} else {
			monitor.succeeded(ctx, &event.CommandSucceededEvent{CommandFinishedEvent: finished})
		}
	}
	// A secret in a filter must never reach logs or spans.
	run(1, "find", bson.D{{Key: "find", Value: "monitor_test_products"}, {Key: "filter", Value: bson.D{{Key: "email", Value: "secret@example.com"}}}}, 5*time.Millisecond, nil)
	run(2, "aggregate", bson.D{{Key: "aggregate", Value: "monitor_test_orders"}}, 120*time.Millisecond, nil)
	run(3, "insert", bson.D{{Key: "insert", Value: "monitor_test_orders"}}, time.Millisecond, errors.New("duplicate key"))
	run(4, "hello", bson.D{{Key: "hello", Value: int32(1)}}, time.Millisecond, nil) // housekeeping: ignored

	// Metrics: per (command, collection), failures counted.
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.GET("/metrics", metrics.Handler())
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, httptest.NewRequest(http.MethodGet, "/metrics", nil))
	body := rec.Body.String()
	for _, want := range []string{
		`mongodb_command_duration_seconds_count{command="find",collection="monitor_test_products"} 1`,
		`mongodb_command_duration_seconds_count{command="aggregate",collection="monitor_test_orders"} 1`,
		`mongodb_command_failures_total{command="insert",collection="monitor_test_orders"} 1`,
		`mongodb_command_failures_total{command="find",collection="monitor_test_products"} 0`,
	} {
		if !strings.Contains(body, want) {
			t.Errorf("missing %s", want)
		}
	}
	if strings.Contains(body, `command="hello"`) {
		t.Error("driver housekeeping was recorded")
	}

	// Spans: one per application command, the failure marked.
	spans := recorder.Ended()
	if len(spans) != 3 {
		t.Fatalf("%d spans, want 3", len(spans))
	}
	if spans[0].Name() != "mongodb find monitor_test_products" {
		t.Errorf("span name %q", spans[0].Name())
	}
	for _, span := range spans {
		for _, attr := range span.Attributes() {
			if strings.Contains(attr.Value.String(), "secret@example.com") {
				t.Fatalf("span %s carries the query: %v", span.Name(), attr)
			}
		}
	}
	if !hasAttr(spans[0].Attributes(), "db.collection.name", "monitor_test_products") {
		t.Errorf("span attributes %v", spans[0].Attributes())
	}
	if spans[2].Status().Code.String() != "Error" {
		t.Errorf("failed command span status %v", spans[2].Status())
	}

	// Slow log: only the 120 ms aggregate, without query contents.
	text := logs.String()
	if strings.Count(text, "slow mongodb command") != 1 || !strings.Contains(text, `"collection":"monitor_test_orders"`) ||
		!strings.Contains(text, `"duration_ms":120`) {
		t.Fatalf("slow log %s", text)
	}
	if strings.Contains(text, "secret@example.com") {
		t.Fatal("the slow log carries query contents")
	}
}

func hasAttr(attrs []attribute.KeyValue, key, value string) bool {
	for _, attr := range attrs {
		if string(attr.Key) == key && attr.Value.AsString() == value {
			return true
		}
	}
	return false
}

// BenchmarkCommandMonitor measures what timing one command costs the
// driver (start and finish hooks, metrics, a no-op span when tracing is off).
func BenchmarkCommandMonitor(b *testing.B) {
	monitor := NewCommandMonitor(100 * time.Millisecond)
	command, _ := bson.Marshal(bson.D{{Key: "find", Value: "products"}, {Key: "filter", Value: bson.D{}}})
	ctx := context.Background()
	var id int64
	for b.Loop() {
		id++
		monitor.Started(ctx, &event.CommandStartedEvent{Command: command, CommandName: "find", DatabaseName: "shop", RequestID: id})
		monitor.Succeeded(ctx, &event.CommandSucceededEvent{CommandFinishedEvent: event.CommandFinishedEvent{
			CommandName: "find", DatabaseName: "shop", RequestID: id, Duration: time.Millisecond,
		}})
	}
}
