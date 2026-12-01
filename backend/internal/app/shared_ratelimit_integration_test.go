//go:build integration

package app_test

import (
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/adapter/mongodb/db"
	"ecommerce/backend/internal/app"
	"ecommerce/backend/internal/platform/config"
)

// secondInstance starts another API on the same database and configuration,
// as a second replica behind a load balancer would run.
func secondInstance(t *testing.T, first *integrationServer, cfg config.Config) *integrationServer {
	t.Helper()
	mongoDB := &db.Mongo{Client: first.database.Client(), Database: first.database}
	application, err := app.New(cfg, mongoDB, app.WithEmailSender(&emailRecorder{}))
	if err != nil {
		t.Fatalf("build second instance: %v", err)
	}
	t.Cleanup(application.Close)
	httpServer := httptest.NewServer(application.Handler)
	t.Cleanup(httpServer.Close)
	return &integrationServer{
		url:      httpServer.URL,
		client:   &http.Client{Timeout: 15 * time.Second},
		database: first.database,
	}
}

func wrongLogin(t *testing.T, server *integrationServer, email string) int {
	t.Helper()
	return server.request(t, http.MethodPost, "/api/v1/auth/login", "", "", map[string]any{
		"email": email, "password": "not-the-password",
	}).status
}

func TestAccountLimitIsSharedAcrossInstancesThroughRedis(t *testing.T) {
	redisURL := strings.TrimSpace(os.Getenv("RATE_LIMIT_TEST_REDIS_URL"))
	if redisURL == "" {
		t.Skip("RATE_LIMIT_TEST_REDIS_URL is not set; use scripts/test-integration.ps1")
	}
	var cfg config.Config
	first := newIntegrationServerWithConfig(t, func(c *config.Config) {
		c.AuthAccountRatePerHour = 1
		c.AuthAccountRateBurst = 2
		c.RateLimitRedisURL = redisURL
		cfg = *c
	})
	second := secondInstance(t, first, cfg)
	// A fresh email per run: buckets outlive the test in the shared Redis.
	email := fmt.Sprintf("shared.limit.%d@example.com", time.Now().UnixNano())

	// One attempt on each instance spends the shared burst of two...
	if status := wrongLogin(t, first, email); status != http.StatusUnauthorized {
		t.Fatalf("instance 1 first attempt: %d, want 401", status)
	}
	if status := wrongLogin(t, second, email); status != http.StatusUnauthorized {
		t.Fatalf("instance 2 first attempt: %d, want 401", status)
	}
	// ...so both instances now refuse, although each saw only one request.
	if status := wrongLogin(t, first, email); status != http.StatusTooManyRequests {
		t.Fatalf("instance 1 after the shared burst: %d, want 429", status)
	}
	if status := wrongLogin(t, second, email); status != http.StatusTooManyRequests {
		t.Fatalf("instance 2 after the shared burst: %d, want 429", status)
	}
}

func TestUnreachableRedisFallsBackToPerInstanceLimits(t *testing.T) {
	server := newIntegrationServerWithConfig(t, func(c *config.Config) {
		c.AuthAccountRatePerHour = 1
		c.AuthAccountRateBurst = 1
		c.RateLimitRedisURL = "redis://127.0.0.1:1/0"
	})
	email := fmt.Sprintf("fallback.limit.%d@example.com", time.Now().UnixNano())
	if status := wrongLogin(t, server, email); status != http.StatusUnauthorized {
		t.Fatalf("first attempt with Redis down: %d, want 401 (requests keep flowing)", status)
	}
	if status := wrongLogin(t, server, email); status != http.StatusTooManyRequests {
		t.Fatalf("second attempt with Redis down: %d, want 429 from the local bucket", status)
	}
}
