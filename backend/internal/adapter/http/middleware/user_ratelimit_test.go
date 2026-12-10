package middleware

import (
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	"ecommerce/backend/internal/domain/model"
	"github.com/gin-gonic/gin"
)

func perUserRouter(rl *RateLimiter, userID *model.ID) *gin.Engine {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.PUT("/limited", func(c *gin.Context) {
		if !userID.IsZero() {
			c.Set("user_id", *userID)
		}
		c.Next()
	}, rl.PerUserLimit(), func(c *gin.Context) {
		c.Status(http.StatusOK)
	})
	return router
}

func putLimited(router http.Handler) *httptest.ResponseRecorder {
	rec := httptest.NewRecorder()
	router.ServeHTTP(rec, httptest.NewRequest(http.MethodPut, "/limited", nil))
	return rec
}

func TestPerUserLimitKeysBySignedInUser(t *testing.T) {
	rl := NewRateLimiter(1.0/3600, 2)
	first := model.NewID()
	current := first
	router := perUserRouter(rl, &current)

	for i := range 2 {
		if rec := putLimited(router); rec.Code != http.StatusOK {
			t.Fatalf("request %d: status %d", i, rec.Code)
		}
	}
	rec := putLimited(router)
	if rec.Code != http.StatusTooManyRequests {
		t.Fatalf("third request for the same user: status %d, want 429", rec.Code)
	}
	if got := rec.Header().Get("Retry-After"); got != "3600" {
		t.Fatalf("Retry-After = %q, want 3600", got)
	}
	if !strings.Contains(rec.Body.String(), `"code":"rate_limited"`) {
		t.Fatalf("body = %s", rec.Body.String())
	}

	current = model.NewID()
	if rec := putLimited(router); rec.Code != http.StatusOK {
		t.Fatalf("another user must have its own bucket: status %d", rec.Code)
	}
}

func TestPerUserLimitPassesAnonymousRequests(t *testing.T) {
	rl := NewRateLimiter(1.0/3600, 1)
	anonymous := model.ID("")
	router := perUserRouter(rl, &anonymous)
	for i := range 3 {
		if rec := putLimited(router); rec.Code != http.StatusOK {
			t.Fatalf("anonymous request %d: status %d", i, rec.Code)
		}
	}
}
