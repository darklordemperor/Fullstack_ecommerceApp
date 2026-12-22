package db

import (
	"context"
	"errors"
	"log/slog"
	"sync"
	"time"

	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/event"
	"go.opentelemetry.io/otel"
	"go.opentelemetry.io/otel/attribute"
	"go.opentelemetry.io/otel/codes"
	"go.opentelemetry.io/otel/trace"

	"ecommerce/backend/internal/platform/metrics"
	"ecommerce/backend/internal/platform/observability"
)

// unmonitored are driver housekeeping commands, not application queries.
var unmonitored = map[string]bool{
	"hello": true, "isMaster": true, "ismaster": true, "ping": true, "buildInfo": true,
	"saslStart": true, "saslContinue": true, "endSessions": true, "killCursors": true,
}

// commandMonitor times every application MongoDB command: a latency
// histogram and failure counter per (command, collection) at /metrics, a
// child span in the request's trace, and a warning log for commands slower
// than slow. Only the command and collection names are kept, never the
// command document (it can hold personal data).
type commandMonitor struct {
	slow     time.Duration
	tracer   trace.Tracer
	inflight sync.Map // request id -> *startedCommand
}

type startedCommand struct {
	collection string
	span       trace.Span
}

// NewCommandMonitor returns the driver hook; commands slower than slow are
// logged (0 turns the log off).
func NewCommandMonitor(slow time.Duration) *event.CommandMonitor {
	m := &commandMonitor{slow: slow, tracer: otel.Tracer("ecommerce/backend/mongodb")}
	return &event.CommandMonitor{Started: m.started, Succeeded: m.succeeded, Failed: m.failed}
}

func (m *commandMonitor) started(ctx context.Context, e *event.CommandStartedEvent) {
	if unmonitored[e.CommandName] {
		return
	}
	collection := commandCollection(e.CommandName, e.Command)
	_, span := m.tracer.Start(ctx, "mongodb "+e.CommandName+" "+collection,
		trace.WithSpanKind(trace.SpanKindClient),
		trace.WithAttributes(
			attribute.String("db.system", "mongodb"),
			attribute.String("db.operation.name", e.CommandName),
			attribute.String("db.collection.name", collection),
			attribute.String("db.namespace", e.DatabaseName),
		),
	)
	m.inflight.Store(e.RequestID, &startedCommand{collection: collection, span: span})
}

func (m *commandMonitor) succeeded(ctx context.Context, e *event.CommandSucceededEvent) {
	m.finish(ctx, &e.CommandFinishedEvent, nil)
}

func (m *commandMonitor) failed(ctx context.Context, e *event.CommandFailedEvent) {
	m.finish(ctx, &e.CommandFinishedEvent, e.Failure)
}

func (m *commandMonitor) finish(ctx context.Context, e *event.CommandFinishedEvent, failure error) {
	value, ok := m.inflight.LoadAndDelete(e.RequestID)
	if !ok {
		return
	}
	command := value.(*startedCommand)
	metrics.RecordMongoCommand(e.CommandName, command.collection, e.Duration, failure != nil)
	if failure != nil {
		// The message can quote a document's values (duplicate key).
		command.span.RecordError(errors.New(observability.MaskText(failure.Error())))
		command.span.SetStatus(codes.Error, "mongodb command failed")
	}
	command.span.End()
	if m.slow > 0 && e.Duration >= m.slow {
		slog.WarnContext(ctx, "slow mongodb command",
			"command", e.CommandName,
			"collection", command.collection,
			"duration_ms", e.Duration.Milliseconds(),
		)
	}
}

// commandCollection reads the collection a command targets: the value of its
// first field for most commands ({"find": "products"}), the "collection"
// field for getMore. Database-level commands have none.
func commandCollection(name string, command bson.Raw) string {
	if name == "getMore" {
		if value, err := command.LookupErr("collection"); err == nil {
			if collection, ok := value.StringValueOK(); ok {
				return collection
			}
		}
		return ""
	}
	element, err := command.IndexErr(0)
	if err != nil {
		return ""
	}
	if collection, ok := element.Value().StringValueOK(); ok {
		return collection
	}
	return ""
}
