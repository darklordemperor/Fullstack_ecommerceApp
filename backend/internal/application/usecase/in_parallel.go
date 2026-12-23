package usecase

import (
	"context"
	"sync"
)

// inParallel runs the reads at the same time and waits for all of them. The
// first error cancels the others and is returned. Not for transactions: a
// MongoDB session does one thing at a time.
func inParallel(ctx context.Context, reads ...func(context.Context) error) error {
	ctx, cancel := context.WithCancelCause(ctx)
	defer cancel(nil)
	var group sync.WaitGroup
	for _, read := range reads {
		group.Go(func() {
			if err := read(ctx); err != nil {
				cancel(err)
			}
		})
	}
	group.Wait()
	return context.Cause(ctx)
}
