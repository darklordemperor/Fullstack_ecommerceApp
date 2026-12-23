package usecase

import (
	"context"
	"errors"
	"testing"
)

func TestInParallelReturnsTheFirstErrorAndStopsTheRest(t *testing.T) {
	broken := errors.New("broken")
	err := inParallel(context.Background(),
		func(context.Context) error { return nil },
		func(context.Context) error { return broken },
		func(ctx context.Context) error { <-ctx.Done(); return ctx.Err() },
	)
	if !errors.Is(err, broken) {
		t.Fatalf("got %v, want the error that came first", err)
	}
}

func TestInParallelWaitsForEveryRead(t *testing.T) {
	var a, b int
	err := inParallel(context.Background(),
		func(context.Context) error { a = 1; return nil },
		func(context.Context) error { b = 2; return nil },
	)
	if err != nil || a+b != 3 {
		t.Fatalf("a=%d b=%d err=%v", a, b, err)
	}
}
