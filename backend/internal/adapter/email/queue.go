package email

import (
	"context"
	"log/slog"
	"sync/atomic"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

var _ domain.EmailSender = (*QueuedSender)(nil)

// QueuedSender takes email delivery out of the request: Send queues the
// message and returns at once, and Run's workers deliver it through next
// with retries. A password-reset request then answers in the same short
// time whether or not the address has an account (the SMTP round trip no
// longer shows), and no request waits on a slow mail server.
//
// The queue lives in memory on purpose: account-code emails carry the code,
// and codes are stored only as HMACs, so they must not be written to the
// database. A message still queued when the process dies is lost; the user
// asks for a new code (codes expire within the hour anyway). A graceful
// shutdown first delivers what is queued, for up to DrainTimeout.
type QueuedSender struct {
	next    domain.EmailSender
	jobs    chan queuedEmail
	workers int
	// stopped is set when shutdown begins: requests still finishing then
	// send directly, since nothing would drain the queue after Run returns.
	stopped atomic.Bool
	// Pauses before each retry; one attempt more than its length is made.
	Backoff []time.Duration
	// AttemptTimeout bounds one delivery attempt.
	AttemptTimeout time.Duration
	// DrainTimeout bounds delivering the queue at shutdown.
	DrainTimeout time.Duration
	// OnResult (may be nil) hears each message's end: delivered or failed.
	OnResult func(result string)
}

type queuedEmail struct {
	ctx     context.Context
	message model.EmailMessage
}

// NewQueuedSender queues up to capacity messages for workers goroutines.
func NewQueuedSender(next domain.EmailSender, capacity, workers int) *QueuedSender {
	return &QueuedSender{
		next:           next,
		jobs:           make(chan queuedEmail, capacity),
		workers:        max(1, workers),
		Backoff:        []time.Duration{2 * time.Second, 10 * time.Second},
		AttemptTimeout: 20 * time.Second,
		DrainTimeout:   10 * time.Second,
	}
}

// Send queues the message. The request's context is kept for its values
// (trace and request ids in the delivery logs) but not its cancellation:
// the request ends long before delivery. A full queue falls back to sending
// right away, so a message is never dropped.
func (q *QueuedSender) Send(ctx context.Context, message model.EmailMessage) error {
	if q.stopped.Load() {
		return q.next.Send(ctx, message)
	}
	select {
	case q.jobs <- queuedEmail{ctx: context.WithoutCancel(ctx), message: message}:
		return nil
	default:
		slog.WarnContext(ctx, "email queue full: sending in the request")
		return q.next.Send(ctx, message)
	}
}

// Depth is how many messages wait in the queue.
func (q *QueuedSender) Depth() int { return len(q.jobs) }

func (q *QueuedSender) report(result string) {
	if q.OnResult != nil {
		q.OnResult(result)
	}
}

// Run delivers queued messages until ctx is cancelled, then delivers what
// is still queued for up to DrainTimeout. It returns when its workers stop.
func (q *QueuedSender) Run(ctx context.Context) {
	done := make(chan struct{})
	for range q.workers {
		go func() {
			defer func() { done <- struct{}{} }()
			for {
				select {
				case job := <-q.jobs:
					q.deliver(ctx, job)
				case <-ctx.Done():
					return
				}
			}
		}()
	}
	for range q.workers {
		<-done
	}
	q.stopped.Store(true)
	q.drain()
}

func (q *QueuedSender) drain() {
	deadline := time.After(q.DrainTimeout)
	for {
		select {
		case job := <-q.jobs:
			q.deliver(context.Background(), job)
		case <-deadline:
			slog.Error("email queue not drained before shutdown", "left", len(q.jobs))
			return
		default:
			return
		}
	}
}

// deliver tries the message once plus once per Backoff entry. stop ends the
// waits between retries (shutdown), not an attempt under way.
func (q *QueuedSender) deliver(stop context.Context, job queuedEmail) {
	var err error
	for attempt := 0; ; attempt++ {
		ctx, cancel := context.WithTimeout(job.ctx, q.AttemptTimeout)
		err = q.next.Send(ctx, job.message)
		cancel()
		if err == nil {
			q.report("delivered")
			return
		}
		if attempt >= len(q.Backoff) {
			break
		}
		slog.WarnContext(job.ctx, "email delivery failed; retrying", "attempt", attempt+1, "error", err)
		select {
		case <-time.After(q.Backoff[attempt]):
		case <-stop.Done():
			// Shutting down: one last attempt now instead of waiting.
			ctx, cancel := context.WithTimeout(job.ctx, q.AttemptTimeout)
			err = q.next.Send(ctx, job.message)
			cancel()
			if err == nil {
				q.report("delivered")
				return
			}
			q.report("failed")
			slog.ErrorContext(job.ctx, "email not delivered", "subject", job.message.Subject, "error", err)
			return
		}
	}
	q.report("failed")
	// The address is personal data and the body may hold a code: log neither.
	slog.ErrorContext(job.ctx, "email not delivered", "subject", job.message.Subject, "error", err)
}
