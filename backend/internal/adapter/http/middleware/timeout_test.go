package middleware

import (
	"net/http"
	"net/http/httptest"
	"testing"
	"time"

	"github.com/gin-gonic/gin"
)

func TestTimeoutWithOverridesGivesReportsTheirOwnBudget(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(TimeoutWithOverrides(time.Second, map[string]time.Duration{"/reports/:id": time.Minute}))
	budgets := map[string]time.Duration{}
	record := func(c *gin.Context) {
		deadline, ok := c.Request.Context().Deadline()
		if !ok {
			t.Fatalf("%s has no deadline", c.FullPath())
		}
		budgets[c.FullPath()] = time.Until(deadline)
	}
	router.GET("/reports/:id", record)
	router.GET("/products", record)
	for _, path := range []string{"/reports/1", "/products"} {
		router.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodGet, path, nil))
	}
	if budget := budgets["/reports/:id"]; budget < 50*time.Second {
		t.Fatalf("report budget %v, want about a minute", budget)
	}
	if budget := budgets["/products"]; budget > time.Second {
		t.Fatalf("default budget %v, want at most a second", budget)
	}
}

func TestTimeoutWithOverridesIgnoresAZeroOverride(t *testing.T) {
	gin.SetMode(gin.TestMode)
	router := gin.New()
	router.Use(TimeoutWithOverrides(time.Minute, map[string]time.Duration{"/reports": 0}))
	var remaining time.Duration
	router.GET("/reports", func(c *gin.Context) {
		deadline, _ := c.Request.Context().Deadline()
		remaining = time.Until(deadline)
	})
	router.ServeHTTP(httptest.NewRecorder(), httptest.NewRequest(http.MethodGet, "/reports", nil))
	if remaining < 50*time.Second {
		t.Fatalf("an unset override must keep the default budget, got %v", remaining)
	}
}
