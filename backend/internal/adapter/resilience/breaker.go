// Package resilience protects the API from a failing outside provider
// (payments, push): a circuit breaker stops calling it for a while after a
// run of failures, so requests fail at once instead of each waiting for a
// timeout, and the provider gets room to recover.
package resilience

import (
	"errors"
	"sync"
	"time"
)

// ErrOpen is returned without calling the provider while the circuit is open.
var ErrOpen = errors.New("circuit open: provider failing, not called")

type state int

const (
	closed state = iota
	open
	halfOpen
)

// Breaker opens after Threshold consecutive failures, refuses calls for
// OpenFor, then lets one probe call through (half-open): its success closes
// the circuit, its failure opens it again. Only failures that say the
// provider is unwell count (see the isFailure argument of Do); a declined
// card is the provider working.
type Breaker struct {
	Name      string
	Threshold int
	OpenFor   time.Duration
	// OnChange (may be nil) observes state changes, e.g. for metrics.
	OnChange func(name string, open bool)
	now      func() time.Time

	mu       sync.Mutex
	state    state
	failures int
	openedAt time.Time
	probing  bool
}

// NewBreaker opens after threshold consecutive failures for openFor.
func NewBreaker(name string, threshold int, openFor time.Duration) *Breaker {
	return &Breaker{Name: name, Threshold: max(1, threshold), OpenFor: openFor, now: time.Now}
}

// Do runs call unless the circuit is open (then ErrOpen, call not made).
// isFailure says whether call's error counts against the provider.
func (b *Breaker) Do(call func() error, isFailure func(error) bool) error {
	if !b.allow() {
		return ErrOpen
	}
	err := call()
	b.record(err != nil && isFailure(err))
	return err
}

func (b *Breaker) allow() bool {
	b.mu.Lock()
	defer b.mu.Unlock()
	switch b.state {
	case open:
		if b.now().Sub(b.openedAt) < b.OpenFor {
			return false
		}
		b.state = halfOpen
		b.probing = true
		return true
	case halfOpen:
		if b.probing {
			return false // one probe at a time
		}
		b.probing = true
		return true
	default:
		return true
	}
}

func (b *Breaker) record(failed bool) {
	b.mu.Lock()
	wasOpen := b.state != closed
	switch {
	case !failed:
		b.state, b.failures, b.probing = closed, 0, false
	case b.state == halfOpen:
		b.state, b.openedAt, b.probing = open, b.now(), false
	default:
		b.failures++
		if b.failures >= b.Threshold {
			b.state, b.openedAt = open, b.now()
		}
	}
	isOpen := b.state != closed
	onChange := b.OnChange
	b.mu.Unlock()
	if onChange != nil && wasOpen != isOpen {
		onChange(b.Name, isOpen)
	}
}

// Open reports whether calls are currently refused.
func (b *Breaker) Open() bool {
	b.mu.Lock()
	defer b.mu.Unlock()
	return b.state == open && b.now().Sub(b.openedAt) < b.OpenFor
}
