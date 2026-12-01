// Package redisratelimit keeps rate-limit token buckets in Redis, so every API
// instance draws from the same bucket for a client or account.
package redisratelimit

import (
	"context"
	"crypto/sha256"
	"encoding/hex"
	"fmt"
	"math"
	"time"

	"github.com/redis/go-redis/v9"
)

// takeScript refills and takes one token atomically. It reads the clock with
// Redis TIME so every instance agrees on elapsed time whatever its own clock
// says. A bucket that does not exist yet starts full. The key expires once a
// full refill would have topped it up anyway.
//
// KEYS[1] bucket; ARGV[1] tokens per second; ARGV[2] burst; ARGV[3] TTL in ms.
// Returns 1 when a token was taken, 0 when the bucket was empty.
var takeScript = redis.NewScript(`
local rate = tonumber(ARGV[1])
local burst = tonumber(ARGV[2])
local clock = redis.call('TIME')
local now = tonumber(clock[1]) + tonumber(clock[2]) / 1000000
local stored = redis.call('HMGET', KEYS[1], 'tokens', 'ts')
local tokens = tonumber(stored[1])
local ts = tonumber(stored[2])
if tokens == nil or ts == nil then
  tokens = burst
  ts = now
end
tokens = math.min(burst, tokens + math.max(0, now - ts) * rate)
local allowed = 0
if tokens >= 1 then
  tokens = tokens - 1
  allowed = 1
end
redis.call('HSET', KEYS[1], 'tokens', tostring(tokens), 'ts', tostring(now))
redis.call('PEXPIRE', KEYS[1], ARGV[3])
return allowed
`)

// Buckets implements the HTTP middleware's SharedBuckets on Redis.
type Buckets struct {
	client redis.UniversalClient
	prefix string
}

// New stores buckets under keys starting with prefix (for example
// "ratelimit:"). Keys are SHA-256 hashed, so client IPs and emails are not
// stored in Redis.
func New(client redis.UniversalClient, prefix string) *Buckets {
	return &Buckets{client: client, prefix: prefix}
}

// Take removes one token from the bucket named key.
func (b *Buckets) Take(ctx context.Context, key string, rate, burst float64) (bool, error) {
	result, err := takeScript.Run(ctx, b.client, []string{b.Key(key)},
		rate, burst, bucketTTL(rate, burst).Milliseconds()).Int()
	if err != nil {
		return false, fmt.Errorf("redis rate-limit bucket: %w", err)
	}
	return result == 1, nil
}

// Key is the Redis key that holds the bucket named key.
func (b *Buckets) Key(key string) string {
	sum := sha256.Sum256([]byte(key))
	return b.prefix + hex.EncodeToString(sum[:16])
}

// bucketTTL is how long an untouched bucket must live: the time a full refill
// takes (an older bucket is full again), plus a second of slack, at least a
// minute. A limiter that never refills keeps its buckets for a day.
func bucketTTL(rate, burst float64) time.Duration {
	if rate <= 0 {
		return 24 * time.Hour
	}
	refill := time.Duration(math.Ceil(burst/rate*1000)) * time.Millisecond
	return max(refill+time.Second, time.Minute)
}

// Connect parses a redis:// or rediss:// URL into a client with short
// timeouts, since every limited request waits on it. It does not dial; an
// unreachable server only makes the limiter fall back to local buckets.
func Connect(url string) (*redis.Client, error) {
	options, err := redis.ParseURL(url)
	if err != nil {
		return nil, fmt.Errorf("parse RATE_LIMIT_REDIS_URL: %w", err)
	}
	options.DialTimeout = time.Second
	options.ReadTimeout = 200 * time.Millisecond
	options.WriteTimeout = 200 * time.Millisecond
	options.PoolTimeout = 200 * time.Millisecond
	options.MaxRetries = 1
	return redis.NewClient(options), nil
}
