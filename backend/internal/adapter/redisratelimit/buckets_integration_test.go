//go:build integration

package redisratelimit

import (
	"context"
	"fmt"
	"os"
	"strings"
	"testing"
	"time"

	"github.com/redis/go-redis/v9"
)

// connectTestRedis returns a client for RATE_LIMIT_TEST_REDIS_URL and a key
// prefix unique to this test, removing its keys afterwards.
func connectTestRedis(t *testing.T) (*redis.Client, string) {
	t.Helper()
	url := strings.TrimSpace(os.Getenv("RATE_LIMIT_TEST_REDIS_URL"))
	if url == "" {
		t.Skip("RATE_LIMIT_TEST_REDIS_URL is not set; use scripts/test-integration.ps1")
	}
	client, err := Connect(url)
	if err != nil {
		t.Fatal(err)
	}
	prefix := fmt.Sprintf("ratelimit-test:%d:", time.Now().UnixNano())
	t.Cleanup(func() {
		ctx := context.Background()
		keys, _ := client.Keys(ctx, prefix+"*").Result()
		if len(keys) > 0 {
			client.Del(ctx, keys...)
		}
		_ = client.Close()
	})
	return client, prefix
}

func TestRedisBucketEnforcesBurstAndRefills(t *testing.T) {
	client, prefix := connectTestRedis(t)
	buckets := New(client, prefix)
	ctx := t.Context()

	for i := range 3 {
		if ok, err := buckets.Take(ctx, "ip:10.0.0.1", 10, 3); err != nil || !ok {
			t.Fatalf("take %d within burst = %v, %v", i, ok, err)
		}
	}
	if ok, err := buckets.Take(ctx, "ip:10.0.0.1", 10, 3); err != nil || ok {
		t.Fatalf("take over burst = %v, %v; want denied", ok, err)
	}
	if ok, err := buckets.Take(ctx, "ip:10.0.0.2", 10, 3); err != nil || !ok {
		t.Fatalf("another client = %v, %v; want its own bucket", ok, err)
	}

	time.Sleep(250 * time.Millisecond) // 10 tokens/s refills two tokens
	if ok, err := buckets.Take(ctx, "ip:10.0.0.1", 10, 3); err != nil || !ok {
		t.Fatalf("take after refill = %v, %v", ok, err)
	}

	ttl, err := client.PTTL(ctx, buckets.Key("ip:10.0.0.1")).Result()
	if err != nil || ttl <= 0 || ttl > time.Minute {
		t.Fatalf("bucket TTL %v (%v); want it to expire within a minute", ttl, err)
	}
	stored, err := client.Keys(ctx, prefix+"*").Result()
	if err != nil {
		t.Fatal(err)
	}
	for _, key := range stored {
		if strings.Contains(key, "10.0.0") {
			t.Fatalf("Redis key %q stores the client IP", key)
		}
	}
}

func TestRedisBucketIsSharedBetweenInstances(t *testing.T) {
	first, prefix := connectTestRedis(t)
	second, err := Connect(os.Getenv("RATE_LIMIT_TEST_REDIS_URL"))
	if err != nil {
		t.Fatal(err)
	}
	t.Cleanup(func() { _ = second.Close() })
	a, b := New(first, prefix), New(second, prefix)
	ctx := t.Context()
	const hourly = 1.0 / 3600

	if ok, _ := a.Take(ctx, "account:email:x@example.com", hourly, 2); !ok {
		t.Fatal("instance A first take denied")
	}
	if ok, _ := b.Take(ctx, "account:email:x@example.com", hourly, 2); !ok {
		t.Fatal("instance B second take denied")
	}
	for name, buckets := range map[string]*Buckets{"A": a, "B": b} {
		if ok, err := buckets.Take(ctx, "account:email:x@example.com", hourly, 2); err != nil || ok {
			t.Fatalf("instance %s third take = %v, %v; the burst is shared", name, ok, err)
		}
	}
}
