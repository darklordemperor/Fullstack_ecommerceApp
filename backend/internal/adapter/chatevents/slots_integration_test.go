//go:build integration

package chatevents

import (
	"context"
	"fmt"
	"os"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
	"github.com/redis/go-redis/v9"
)

// TestRedisSlotsCapStreamsAcrossInstances gives two instances one Redis: the
// cap counts streams on both, a released slot is reusable on the other, and
// a lease nobody released (its instance died) expires.
func TestRedisSlotsCapStreamsAcrossInstances(t *testing.T) {
	url := strings.TrimSpace(os.Getenv("RATE_LIMIT_TEST_REDIS_URL"))
	if url == "" {
		t.Skip("RATE_LIMIT_TEST_REDIS_URL is not set; use scripts/test-integration.ps1")
	}
	options, err := redis.ParseURL(url)
	if err != nil {
		t.Fatal(err)
	}
	prefix := fmt.Sprintf("chat-streams-test:%d:", time.Now().UnixNano())
	ctx := context.Background()
	const limit = 3
	instances := make([]*RedisSlots, 2)
	for i := range instances {
		client := redis.NewClient(options)
		t.Cleanup(func() { _ = client.Close() })
		instances[i] = NewRedisSlots(client, prefix, limit, time.Minute)
	}
	user, other := model.NewID(), model.NewID()

	var releases []func()
	for i := range limit {
		release, ok := instances[i%2].Acquire(ctx, user)
		if !ok {
			t.Fatalf("stream %d within the cap was refused", i+1)
		}
		releases = append(releases, release)
	}
	for i, instance := range instances {
		if _, ok := instance.Acquire(ctx, user); ok {
			t.Fatalf("instance %d allowed a stream over the shared cap", i)
		}
	}
	if release, ok := instances[1].Acquire(ctx, other); !ok {
		t.Fatal("another account's stream was refused")
	} else {
		release()
	}
	releases[0]()
	releases[0]()
	reopened, ok := instances[1].Acquire(ctx, user)
	if !ok {
		t.Fatal("a slot released on one instance was not reusable on the other")
	}
	if _, ok := instances[0].Acquire(ctx, user); ok {
		t.Fatal("a double release freed an extra slot")
	}
	reopened()

	// An instance that died never releases; its leases expire. The clock
	// moves past the lease instead of the test sleeping.
	expired := instances[0]
	expired.now = func() time.Time { return time.Now().Add(2 * time.Minute) }
	release, ok := expired.Acquire(ctx, user)
	if !ok {
		t.Fatal("expired leases still counted against the cap")
	}
	release()
	for _, release := range releases[1:] {
		release()
	}
}

// TestRedisSlotsFallBackWhenRedisFails keeps the cap per instance while
// Redis is unreachable.
func TestRedisSlotsFallBackWhenRedisFails(t *testing.T) {
	client := redis.NewClient(&redis.Options{Addr: "127.0.0.1:1", MaxRetries: -1, DialTimeout: 100 * time.Millisecond})
	t.Cleanup(func() { _ = client.Close() })
	slots := NewRedisSlots(client, "chat-streams-down:", 1, time.Minute)
	ctx := context.Background()
	user := model.NewID()
	release, ok := slots.Acquire(ctx, user)
	if !ok {
		t.Fatal("the fallback refused the first stream")
	}
	if _, ok := slots.Acquire(ctx, user); ok {
		t.Fatal("the fallback did not cap streams")
	}
	release()
	if open := slots.fallback.Open(); open != 0 {
		t.Fatalf("%d fallback slots left after release", open)
	}
}
