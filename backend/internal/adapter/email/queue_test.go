package email

import (
	"context"
	"errors"
	"sync"
	"sync/atomic"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

// fakeSender records deliveries; it can block or fail its first attempts.
type fakeSender struct {
	mu        sync.Mutex
	delivered []model.EmailMessage
	attempts  atomic.Int64
	failFirst int64
	delay     time.Duration
	sawCancel atomic.Bool
}

func (f *fakeSender) Send(ctx context.Context, message model.EmailMessage) error {
	attempt := f.attempts.Add(1)
	if f.delay > 0 {
		select {
		case <-time.After(f.delay):
		case <-ctx.Done():
			f.sawCancel.Store(true)
			return ctx.Err()
		}
	}
	if attempt <= f.failFirst {
		return errors.New("smtp unavailable")
	}
	f.mu.Lock()
	defer f.mu.Unlock()
	f.delivered = append(f.delivered, message)
	return nil
}

func (f *fakeSender) count() int {
	f.mu.Lock()
	defer f.mu.Unlock()
	return len(f.delivered)
}

func waitFor(t *testing.T, what string, condition func() bool) {
	t.Helper()
	deadline := time.Now().Add(3 * time.Second)
	for !condition() {
		if time.Now().After(deadline) {
			t.Fatalf("timed out waiting for %s", what)
		}
		time.Sleep(5 * time.Millisecond)
	}
}

func TestQueuedSenderAnswersAtOnceAndDeliversLater(t *testing.T) {
	slow := &fakeSender{delay: 300 * time.Millisecond}
	queue := NewQueuedSender(slow, 10, 2)
	ctx, stop := context.WithCancel(context.Background())
	defer stop()
	go queue.Run(ctx)

	request, cancelRequest := context.WithCancel(context.Background())
	began := time.Now()
	if err := queue.Send(request, model.EmailMessage{To: "a@example.com", Subject: "Reset"}); err != nil {
		t.Fatal(err)
	}
	if took := time.Since(began); took > 20*time.Millisecond {
		t.Fatalf("Send took %v with a 300 ms mail server: it must not wait for delivery", took)
	}
	cancelRequest() // the request ends before delivery; delivery must go on
	waitFor(t, "delivery", func() bool { return slow.count() == 1 })
	if slow.sawCancel.Load() {
		t.Fatal("delivery used the finished request's cancellation")
	}
}

func TestQueuedSenderRetriesFailedDeliveries(t *testing.T) {
	flaky := &fakeSender{failFirst: 2}
	queue := NewQueuedSender(flaky, 10, 1)
	queue.Backoff = []time.Duration{time.Millisecond, time.Millisecond}
	results := make(chan string, 1)
	queue.OnResult = func(result string) { results <- result }
	ctx, stop := context.WithCancel(context.Background())
	defer stop()
	go queue.Run(ctx)

	_ = queue.Send(context.Background(), model.EmailMessage{To: "b@example.com"})
	waitFor(t, "delivery after two failures", func() bool { return flaky.count() == 1 })
	if attempts := flaky.attempts.Load(); attempts != 3 {
		t.Fatalf("%d attempts, want 3", attempts)
	}
	if result := <-results; result != "delivered" {
		t.Fatalf("reported %q", result)
	}
}

func TestQueuedSenderGivesUpAfterTheLastRetry(t *testing.T) {
	down := &fakeSender{failFirst: 100}
	queue := NewQueuedSender(down, 10, 1)
	queue.Backoff = []time.Duration{time.Millisecond}
	results := make(chan string, 1)
	queue.OnResult = func(result string) { results <- result }
	ctx, stop := context.WithCancel(context.Background())
	defer stop()
	go queue.Run(ctx)

	_ = queue.Send(context.Background(), model.EmailMessage{To: "c@example.com"})
	waitFor(t, "two attempts", func() bool { return down.attempts.Load() == 2 })
	time.Sleep(20 * time.Millisecond)
	if attempts := down.attempts.Load(); attempts != 2 {
		t.Fatalf("%d attempts, want exactly 2 (one retry)", attempts)
	}
	if result := <-results; result != "failed" {
		t.Fatalf("reported %q", result)
	}
}

func TestQueuedSenderDeliversWhatIsQueuedAtShutdown(t *testing.T) {
	sender := &fakeSender{}
	queue := NewQueuedSender(sender, 10, 1)
	// Nothing runs yet: the messages wait in the queue.
	for range 3 {
		_ = queue.Send(context.Background(), model.EmailMessage{To: "d@example.com"})
	}
	ctx, stop := context.WithCancel(context.Background())
	stop() // shutdown before the workers started
	finished := make(chan struct{})
	go func() { queue.Run(ctx); close(finished) }()
	select {
	case <-finished:
	case <-time.After(3 * time.Second):
		t.Fatal("Run did not return after draining")
	}
	if sender.count() != 3 {
		t.Fatalf("%d of 3 queued messages delivered at shutdown", sender.count())
	}
}

func TestQueuedSenderSendsInTheRequestWhenFull(t *testing.T) {
	sender := &fakeSender{}
	queue := NewQueuedSender(sender, 1, 1) // no workers running: the queue stays full
	_ = queue.Send(context.Background(), model.EmailMessage{To: "queued@example.com"})
	if err := queue.Send(context.Background(), model.EmailMessage{To: "overflow@example.com"}); err != nil {
		t.Fatal(err)
	}
	if sender.count() != 1 || sender.delivered[0].To != "overflow@example.com" {
		t.Fatalf("overflow not sent in the request: %v", sender.delivered)
	}
}

func TestQueuedSenderSendsDirectlyOnceShutdownBegan(t *testing.T) {
	sender := &fakeSender{}
	queue := NewQueuedSender(sender, 10, 1)
	ctx, stop := context.WithCancel(context.Background())
	stop()
	queue.Run(ctx) // returns at once: nothing queued
	// A request finishing during the HTTP server's shutdown sends now.
	if err := queue.Send(context.Background(), model.EmailMessage{To: "late@example.com"}); err != nil {
		t.Fatal(err)
	}
	if sender.count() != 1 {
		t.Fatal("a message sent after shutdown was queued with nothing left to deliver it")
	}
}
