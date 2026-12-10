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

// TestRedisSharesEventsBetweenInstances runs two brokers, as two API
// instances would, on one Redis: an event published on one reaches a chat
// open on the other.
func TestRedisSharesEventsBetweenInstances(t *testing.T) {
	url := strings.TrimSpace(os.Getenv("RATE_LIMIT_TEST_REDIS_URL"))
	if url == "" {
		t.Skip("RATE_LIMIT_TEST_REDIS_URL is not set; use scripts/test-integration.ps1")
	}
	options, err := redis.ParseURL(url)
	if err != nil {
		t.Fatal(err)
	}
	prefix := fmt.Sprintf("chat-events-test:%d:", time.Now().UnixNano())
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()
	instances := make([]*Redis, 2)
	for i := range instances {
		client := redis.NewClient(options)
		t.Cleanup(func() { _ = client.Close() })
		instances[i] = NewRedis(client, prefix)
		go instances[i].Run(ctx)
	}
	conversation := model.NewID()
	events, stop := instances[1].Subscribe(ctx, conversation)
	defer stop()

	// The pattern subscription starts asynchronously; publish until the other
	// instance hears it.
	deadline := time.After(5 * time.Second)
	for {
		instances[0].Publish(ctx, conversation)
		select {
		case <-events:
			return
		case <-time.After(100 * time.Millisecond):
		case <-deadline:
			t.Fatal("the other instance never received the event")
		}
	}
}
