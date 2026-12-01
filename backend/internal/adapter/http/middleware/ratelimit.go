package middleware

import (
	"context"
	"log/slog"
	"net/http"
	"sync"
	"sync/atomic"
	"time"

	"ecommerce/backend/internal/adapter/http/httpx"
	"github.com/gin-gonic/gin"
)

// SharedBuckets keeps token buckets that every API instance sees (Redis in
// production). Take removes one token from the bucket named key, refilled at
// rate tokens per second up to burst, and reports whether one was available.
type SharedBuckets interface {
	Take(ctx context.Context, key string, rate, burst float64) (bool, error)
}

// sharedTimeout bounds how long a request waits on the shared store before
// the limiter falls back to its local buckets.
const sharedTimeout = 150 * time.Millisecond

// sharedFailureLogEvery throttles the "shared store unavailable" warning.
const sharedFailureLogEvery = time.Minute

// RateLimiter is a token-bucket limiter keyed by client IP or account.
//
// Without shared buckets it is in-memory and limits each API instance on its
// own. With shared buckets (WithShared) every instance draws from the same
// bucket, so running more instances does not multiply the limit. If the shared
// store fails or is slow, the request is checked against this instance's local
// buckets instead, so an outage degrades to per-instance limits rather than
// rejecting or waving through all traffic.
type RateLimiter struct {
	mu      sync.Mutex
	buckets map[string]*tokenBucket
	rate    float64 // tokens refilled per second
	burst   float64 // bucket capacity

	shared         SharedBuckets
	sharedName     string
	lastFailureLog atomic.Int64 // unix nanoseconds of the last logged failure
}

type tokenBucket struct {
	tokens   float64
	lastSeen time.Time
}

// NewRateLimiter allows `rate` requests/sec per client with a burst of `burst`,
// and starts a background sweeper that evicts idle buckets so memory stays
// bounded under churn.
func NewRateLimiter(rate, burst float64) *RateLimiter {
	rl := &RateLimiter{buckets: make(map[string]*tokenBucket), rate: rate, burst: burst}
	go rl.sweep()
	return rl
}

// WithShared draws from shared buckets under the given name (which keeps
// limiters with different rates apart) and keeps the local buckets as the
// fallback. A nil store leaves the limiter in-memory.
func (rl *RateLimiter) WithShared(store SharedBuckets, name string) *RateLimiter {
	rl.shared = store
	rl.sharedName = name
	return rl
}

// Middleware rejects requests over the limit with 429 and a Retry-After hint.
func (rl *RateLimiter) Middleware() gin.HandlerFunc {
	return func(c *gin.Context) {
		if !rl.allowRequest(c.Request.Context(), c.ClientIP()) {
			c.Header("Retry-After", "1")
			httpx.Error(c, http.StatusTooManyRequests, httpx.CodeRateLimited,
				"too many requests, please slow down")
			c.Abort()
			return
		}
		c.Next()
	}
}

// allowRequest checks the shared bucket when there is one, else (or when it
// fails) this instance's bucket.
func (rl *RateLimiter) allowRequest(ctx context.Context, key string) bool {
	if rl.shared != nil {
		sharedCtx, cancel := context.WithTimeout(ctx, sharedTimeout)
		allowed, err := rl.shared.Take(sharedCtx, rl.sharedName+":"+key, rl.rate, rl.burst)
		cancel()
		if err == nil {
			return allowed
		}
		rl.reportSharedFailure(err)
	}
	return rl.allow(key)
}

func (rl *RateLimiter) reportSharedFailure(err error) {
	now := time.Now().UnixNano()
	last := rl.lastFailureLog.Load()
	if now-last < int64(sharedFailureLogEvery) || !rl.lastFailureLog.CompareAndSwap(last, now) {
		return
	}
	slog.Warn("shared rate-limit store unavailable; using per-instance limits",
		"limiter", rl.sharedName, "error", err)
}

func (rl *RateLimiter) allow(key string) bool {
	rl.mu.Lock()
	defer rl.mu.Unlock()

	now := time.Now()
	b := rl.buckets[key]
	if b == nil {
		// First request from this client consumes one token of a full bucket.
		rl.buckets[key] = &tokenBucket{tokens: rl.burst - 1, lastSeen: now}
		return true
	}
	b.tokens = min(rl.burst, b.tokens+now.Sub(b.lastSeen).Seconds()*rl.rate)
	b.lastSeen = now
	if b.tokens < 1 {
		return false
	}
	b.tokens--
	return true
}

func (rl *RateLimiter) sweep() {
	ticker := time.NewTicker(5 * time.Minute)
	defer ticker.Stop()
	for range ticker.C {
		rl.evictIdle(time.Now())
	}
}

// idleTTL is how long an untouched bucket is kept. A bucket idle for longer
// than a full refill is full again, so dropping it changes nothing; slow
// limits (a few requests per hour) keep their buckets that long.
func (rl *RateLimiter) idleTTL() time.Duration {
	ttl := 10 * time.Minute
	if rl.rate > 0 {
		if refill := time.Duration(rl.burst / rl.rate * float64(time.Second)); refill > ttl {
			ttl = refill
		}
	}
	return ttl
}

func (rl *RateLimiter) evictIdle(now time.Time) {
	ttl := rl.idleTTL()
	rl.mu.Lock()
	defer rl.mu.Unlock()
	for key, b := range rl.buckets {
		if now.Sub(b.lastSeen) > ttl {
			delete(rl.buckets, key)
		}
	}
}
