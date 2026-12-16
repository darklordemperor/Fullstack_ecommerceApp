package middleware

import (
	"net/http"
	"strconv"
	"time"

	"github.com/gin-gonic/gin"

	"ecommerce/backend/internal/adapter/http/httpx"
)

// LoadShed caps the requests one instance works on at once. A request that
// finds every slot taken waits up to wait for one (absorbing a short burst),
// then gets 503 overloaded with Retry-After instead of queuing until its
// timeout: under overload the instance keeps answering the requests it has
// room for quickly, clients back off, and a load balancer can send traffic
// to other instances. onShed (may be nil) counts each refusal.
//
// Routes in exempt (gin route templates) skip the cap: health checks and
// metrics must answer under load, and the long-lived chat event streams
// have their own per-account cap.
func LoadShed(maxInFlight int, wait time.Duration, onShed func(), exempt ...string) gin.HandlerFunc {
	if maxInFlight <= 0 {
		return func(c *gin.Context) { c.Next() }
	}
	slots := make(chan struct{}, maxInFlight)
	skip := make(map[string]bool, len(exempt))
	for _, route := range exempt {
		skip[route] = true
	}
	retryAfter := strconv.Itoa(max(1, int(wait.Round(time.Second)/time.Second)))
	return func(c *gin.Context) {
		if skip[c.FullPath()] {
			c.Next()
			return
		}
		if !acquireSlot(c, slots, wait) {
			if onShed != nil {
				onShed()
			}
			c.Header("Retry-After", retryAfter)
			httpx.Error(c, http.StatusServiceUnavailable, httpx.CodeOverloaded, "server is busy; retry shortly")
			c.Abort()
			return
		}
		defer func() { <-slots }()
		c.Next()
	}
}

func acquireSlot(c *gin.Context, slots chan struct{}, wait time.Duration) bool {
	select {
	case slots <- struct{}{}:
		return true
	default:
	}
	if wait <= 0 {
		return false
	}
	timer := time.NewTimer(wait)
	defer timer.Stop()
	select {
	case slots <- struct{}{}:
		return true
	case <-timer.C:
		return false
	case <-c.Request.Context().Done():
		return false
	}
}
