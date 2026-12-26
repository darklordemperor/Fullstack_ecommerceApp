package usecase

import (
	"context"
	"log/slog"
	"time"
)

// sweep calls work on an interval until ctx ends. A call that filled its
// batch is followed by the next one at once.
func sweep(
	ctx context.Context, name string, interval time.Duration, batch int,
	work func(ctx context.Context, limit int) (int, error),
) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		handled, err := work(ctx, batch)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, name+" sweep failed", "error", err)
		}
		delay := interval
		if handled == batch && err == nil {
			delay = 0
		}
		timer.Reset(delay)
	}
}
