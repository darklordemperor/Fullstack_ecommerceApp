package middleware

import (
	"io"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

func perAccountRouter(rl *RateLimiter, userID model.ID) (*gin.Engine, *[]string) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	bodies := []string{}
	router.POST("/limited", func(c *gin.Context) {
		if !userID.IsZero() {
			c.Set("user_id", userID)
		}
		c.Next()
	}, rl.PerAccountLimit(), func(c *gin.Context) {
		raw, _ := io.ReadAll(c.Request.Body)
		bodies = append(bodies, string(raw))
		c.Status(http.StatusAccepted)
	})
	return router, &bodies
}

func postJSON(router http.Handler, body string) *httptest.ResponseRecorder {
	req := httptest.NewRequest(http.MethodPost, "/limited", strings.NewReader(body))
	req.Header.Set("Content-Type", "application/json")
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, req)
	return rec
}

func TestPerAccountLimitKeysByNormalizedEmail(t *testing.T) {
	rl := NewRateLimiter(1.0/3600, 2)
	router, bodies := perAccountRouter(rl, model.ID(""))

	for i, email := range []string{"Shopper@Example.com", " shopper@example.com "} {
		if rec := postJSON(router, `{"email":"`+email+`"}`); rec.Code != http.StatusAccepted {
			t.Fatalf("request %d: status %d", i, rec.Code)
		}
	}
	rec := postJSON(router, `{"email":"SHOPPER@example.com"}`)
	if rec.Code != http.StatusTooManyRequests {
		t.Fatalf("third attempt for the same email: status %d, want 429", rec.Code)
	}
	if got := rec.Header().Get("Retry-After"); got != "3600" {
		t.Fatalf("Retry-After = %q, want 3600", got)
	}
	if !strings.Contains(rec.Body.String(), `"code":"rate_limited"`) {
		t.Fatalf("body = %s", rec.Body.String())
	}
	if rec := postJSON(router, `{"email":"other@example.com"}`); rec.Code != http.StatusAccepted {
		t.Fatalf("another email must have its own bucket: status %d", rec.Code)
	}
	if (*bodies)[0] != `{"email":"Shopper@Example.com"}` {
		t.Fatalf("handler must receive the original body, got %q", (*bodies)[0])
	}
}

func TestPerAccountLimitFallsBackToSignedInUser(t *testing.T) {
	rl := NewRateLimiter(1.0/3600, 1)
	userID := model.NewID()
	router, _ := perAccountRouter(rl, userID)

	if rec := postJSON(router, `{"code":"123456"}`); rec.Code != http.StatusAccepted {
		t.Fatalf("first code attempt: status %d", rec.Code)
	}
	if rec := postJSON(router, `{"code":"654321"}`); rec.Code != http.StatusTooManyRequests {
		t.Fatalf("second code attempt for the same user: status %d, want 429", rec.Code)
	}
}

func TestPerAccountLimitPassesRequestsWithoutAKey(t *testing.T) {
	rl := NewRateLimiter(1.0/3600, 1)
	router, _ := perAccountRouter(rl, model.ID(""))
	for i := 0; i < 3; i++ {
		if rec := postJSON(router, `not json`); rec.Code != http.StatusAccepted {
			t.Fatalf("request %d without an email: status %d", i, rec.Code)
		}
	}
}

func TestRateLimiterKeepsSlowBucketsUntilRefilled(t *testing.T) {
	rl := &RateLimiter{buckets: map[string]*tokenBucket{}, rate: 1.0 / 360, burst: 5}
	if ttl := rl.idleTTL(); ttl.Minutes() != 30 {
		t.Fatalf("idle TTL = %v, want 30m (a full refill)", ttl)
	}
	rl.allow("email:a@example.com")
	rl.evictIdle(rl.buckets["email:a@example.com"].lastSeen.Add(20 * 60e9))
	if _, ok := rl.buckets["email:a@example.com"]; !ok {
		t.Fatal("a bucket still refilling must not be evicted")
	}
}
