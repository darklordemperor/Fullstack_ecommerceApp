package resilience

import (
	"errors"
	"sync"
	"testing"
	"time"
)

var (
	errDown     = errors.New("provider down")
	errDeclined = errors.New("card declined")
)

func countsDown(err error) bool { return errors.Is(err, errDown) }

type clock struct{ t time.Time }

func (c *clock) now() time.Time { return c.t }

func newTestBreaker() (*Breaker, *clock, *[]bool) {
	c := &clock{t: time.Unix(1_000_000, 0)}
	b := NewBreaker("stripe", 3, 30*time.Second)
	b.now = c.now
	changes := &[]bool{}
	b.OnChange = func(name string, open bool) { *changes = append(*changes, open) }
	return b, c, changes
}

func TestBreakerOpensAfterConsecutiveFailuresAndRefusesCalls(t *testing.T) {
	b, _, changes := newTestBreaker()
	calls := 0
	failing := func() error { calls++; return errDown }
	for range 3 {
		_ = b.Do(failing, countsDown)
	}
	if !b.Open() || len(*changes) != 1 || !(*changes)[0] {
		t.Fatalf("open=%v changes=%v after 3 failures", b.Open(), *changes)
	}
	if err := b.Do(failing, countsDown); !errors.Is(err, ErrOpen) || calls != 3 {
		t.Fatalf("err %v, %d calls: an open circuit must not call the provider", err, calls)
	}
}

func TestBreakerIgnoresBusinessErrorsAndResetsOnSuccess(t *testing.T) {
	b, _, _ := newTestBreaker()
	_ = b.Do(func() error { return errDown }, countsDown)
	_ = b.Do(func() error { return errDown }, countsDown)
	_ = b.Do(func() error { return nil }, countsDown) // success resets the run
	_ = b.Do(func() error { return errDown }, countsDown)
	for range 5 {
		_ = b.Do(func() error { return errDeclined }, countsDown) // the provider answering
	}
	if b.Open() {
		t.Fatal("opened on declines and a broken run of failures")
	}
}

func TestBreakerProbesAfterTheOpenPeriod(t *testing.T) {
	b, c, changes := newTestBreaker()
	for range 3 {
		_ = b.Do(func() error { return errDown }, countsDown)
	}
	c.t = c.t.Add(31 * time.Second)
	// A failed probe opens it again for another period.
	if err := b.Do(func() error { return errDown }, countsDown); !errors.Is(err, errDown) {
		t.Fatalf("probe err %v, want the provider's error", err)
	}
	if err := b.Do(func() error { return nil }, countsDown); !errors.Is(err, ErrOpen) {
		t.Fatalf("after a failed probe: err %v, want ErrOpen", err)
	}
	c.t = c.t.Add(31 * time.Second)
	if err := b.Do(func() error { return nil }, countsDown); err != nil {
		t.Fatalf("successful probe err %v", err)
	}
	if b.Open() || (*changes)[len(*changes)-1] {
		t.Fatalf("a successful probe must close the circuit; changes %v", *changes)
	}
}

func TestBreakerLetsOneProbeThroughAtATime(t *testing.T) {
	b, c, _ := newTestBreaker()
	for range 3 {
		_ = b.Do(func() error { return errDown }, countsDown)
	}
	c.t = c.t.Add(31 * time.Second)
	release := make(chan struct{})
	probing := make(chan struct{})
	var wg sync.WaitGroup
	wg.Go(func() {
		_ = b.Do(func() error { close(probing); <-release; return nil }, countsDown)
	})
	<-probing
	if err := b.Do(func() error { return nil }, countsDown); !errors.Is(err, ErrOpen) {
		t.Fatalf("second call during the probe: %v, want ErrOpen", err)
	}
	close(release)
	wg.Wait()
	if err := b.Do(func() error { return nil }, countsDown); err != nil {
		t.Fatalf("after the probe succeeded: %v", err)
	}
}
