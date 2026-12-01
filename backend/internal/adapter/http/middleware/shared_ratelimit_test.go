package middleware

import (
	"context"
	"errors"
	"net/http"
	"net/http/httptest"
	"strings"
	"sync"
	"testing"

	"github.com/gin-gonic/gin"
)

// fakeShared is an in-memory SharedBuckets that records calls.
type fakeShared struct {
	mu     sync.Mutex
	err    error
	tokens map[string]float64
	keys   []string
	rates  [][2]float64
}

func (f *fakeShared) Take(ctx context.Context, key string, rate, burst float64) (bool, error) {
	f.mu.Lock()
	defer f.mu.Unlock()
	f.keys = append(f.keys, key)
	f.rates = append(f.rates, [2]float64{rate, burst})
	if _, ok := ctx.Deadline(); !ok {
		return false, errors.New("shared call without a deadline")
	}
	if f.err != nil {
		return false, f.err
	}
	if f.tokens == nil {
		f.tokens = map[string]float64{}
	}
	left, seen := f.tokens[key]
	if !seen {
		left = burst
	}
	if left < 1 {
		return false, nil
	}
	f.tokens[key] = left - 1
	return true, nil
}

func TestSharedBucketsDecideWhenAvailable(t *testing.T) {
	shared := &fakeShared{}
	rl := NewRateLimiter(1, 2).WithShared(shared, "ip")

	for i := range 2 {
		if !rl.allowRequest(context.Background(), "10.0.0.1") {
			t.Fatalf("request %d within the shared burst was rejected", i)
		}
	}
	if rl.allowRequest(context.Background(), "10.0.0.1") {
		t.Fatal("request over the shared burst was allowed")
	}
	if shared.keys[0] != "ip:10.0.0.1" {
		t.Fatalf("shared key %q, want it namespaced by limiter name", shared.keys[0])
	}
	if shared.rates[0] != [2]float64{1, 2} {
		t.Fatalf("shared rate/burst %v, want the limiter's own", shared.rates[0])
	}
	if len(rl.buckets) != 0 {
		t.Fatal("local buckets must stay unused while the shared store answers")
	}
}

func TestSharedStoreFailureFallsBackToLocalBuckets(t *testing.T) {
	shared := &fakeShared{err: errors.New("connection refused")}
	rl := NewRateLimiter(1.0/3600, 1).WithShared(shared, "account")

	if !rl.allowRequest(context.Background(), "email:a@example.com") {
		t.Fatal("first request must pass on the local fallback")
	}
	if rl.allowRequest(context.Background(), "email:a@example.com") {
		t.Fatal("the local fallback must still enforce the limit")
	}
	if len(shared.keys) != 2 {
		t.Fatalf("shared store tried %d times, want every request to try it first", len(shared.keys))
	}
}

func TestNilSharedStoreKeepsTheLimiterLocal(t *testing.T) {
	var shared SharedBuckets
	rl := NewRateLimiter(1, 1).WithShared(shared, "ip")
	if !rl.allowRequest(context.Background(), "a") || rl.allowRequest(context.Background(), "a") {
		t.Fatal("a limiter without a shared store must use its local bucket")
	}
}

func TestPerAccountLimitUsesSharedBuckets(t *testing.T) {
	shared := &fakeShared{}
	router := gin.New()
	router.POST("/login", NewRateLimiter(1.0/3600, 1).WithShared(shared, "account").PerAccountLimit(),
		func(c *gin.Context) { c.Status(http.StatusNoContent) })

	statuses := make([]int, 0, 2)
	for range 2 {
		request := httptest.NewRequest(http.MethodPost, "/login", strings.NewReader(`{"email":"A@Example.com"}`))
		request.Header.Set("Content-Type", "application/json")
		recorder := httptest.NewRecorder()
		router.ServeHTTP(recorder, request)
		statuses = append(statuses, recorder.Code)
	}
	if statuses[0] != http.StatusNoContent || statuses[1] != http.StatusTooManyRequests {
		t.Fatalf("statuses %v, want 204 then 429", statuses)
	}
	if shared.keys[0] != "account:email:a@example.com" {
		t.Fatalf("shared key %q", shared.keys[0])
	}
}
