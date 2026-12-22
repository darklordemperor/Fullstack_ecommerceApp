package observability

import (
	"context"
	"time"

	"ecommerce/backend/internal/platform/metrics"
)

// Workers reports background work to /metrics (usecase.WorkObserver).
type Workers struct{}

func (Workers) Polled(worker string) { metrics.RecordWorkerPoll(worker) }

func (Workers) Started(ctx context.Context, worker string) (context.Context, func(error)) {
	return ctx, func(err error) {
		metrics.RecordWorkerItem(worker, err != nil)
	}
}

// Provider names the outside service a call goes to and which errors mean
// it is unwell; a declined card or a rejected token is the service working.
type Provider struct {
	Name      string
	IsFailure func(error) bool
}

// Call makes one call to the provider and records its duration and whether
// the provider failed. operation is a fixed name, never an id.
func (p Provider) Call(ctx context.Context, operation string, call func(context.Context) error) error {
	began := time.Now()
	err := call(ctx)
	metrics.RecordProviderCall(p.Name, operation, time.Since(began), err != nil && p.IsFailure(err))
	return err
}
