package redisratelimit

import (
	"context"
	"strings"
	"testing"
	"time"
)

func TestKeyIsHashedAndPrefixed(t *testing.T) {
	buckets := New(nil, "ratelimit:")
	key := buckets.Key("account:email:a@example.com")
	if !strings.HasPrefix(key, "ratelimit:") {
		t.Fatalf("key %q lacks the prefix", key)
	}
	if strings.Contains(key, "example.com") || strings.Contains(key, "account") {
		t.Fatalf("key %q leaks the limited identity", key)
	}
	if len(key) != len("ratelimit:")+32 {
		t.Fatalf("key %q, want 32 hex characters after the prefix", key)
	}
	if key != buckets.Key("account:email:a@example.com") || key == buckets.Key("account:email:b@example.com") {
		t.Fatal("keys must be stable per identity and distinct across identities")
	}
}

func TestBucketTTLCoversAFullRefill(t *testing.T) {
	cases := []struct {
		rate, burst float64
		want        time.Duration
	}{
		{rate: 20, burst: 40, want: time.Minute},                           // refills in 2s
		{rate: 20.0 / 3600, burst: 10, want: 30*time.Minute + time.Second}, // 20/hour
		{rate: 0, burst: 5, want: 24 * time.Hour},
	}
	for _, tc := range cases {
		if got := bucketTTL(tc.rate, tc.burst); got != tc.want {
			t.Errorf("bucketTTL(%v, %v) = %v, want %v", tc.rate, tc.burst, got, tc.want)
		}
	}
}

func TestConnectRejectsABadURL(t *testing.T) {
	if _, err := Connect("http://not-redis"); err == nil {
		t.Fatal("a non-redis URL must fail at startup")
	}
}

func TestTakeReportsAnUnreachableServer(t *testing.T) {
	client, err := Connect("redis://127.0.0.1:1/0")
	if err != nil {
		t.Fatal(err)
	}
	defer client.Close()
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	allowed, err := New(client, "ratelimit:").Take(ctx, "ip:1.2.3.4", 1, 1)
	if err == nil || allowed {
		t.Fatalf("Take = %v, %v; want an error so the limiter falls back", allowed, err)
	}
}
