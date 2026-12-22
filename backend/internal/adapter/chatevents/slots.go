package chatevents

import (
	"context"
	"log/slog"
	"strconv"
	"sync"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/redis/go-redis/v9"
)

var (
	_ domain.ChatStreamSlots = (*LocalSlots)(nil)
	_ domain.ChatStreamSlots = (*RedisSlots)(nil)
)

// LocalSlots counts each account's open streams on this instance only.
type LocalSlots struct {
	mu      sync.Mutex
	streams map[model.ID]int
	limit   int
}

func NewLocalSlots(limit int) *LocalSlots {
	return &LocalSlots{streams: map[model.ID]int{}, limit: limit}
}

func (s *LocalSlots) Acquire(_ context.Context, userID model.ID) (func(), bool) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.streams[userID] >= s.limit {
		return nil, false
	}
	s.streams[userID]++
	var once sync.Once
	return func() { once.Do(func() { s.release(userID) }) }, true
}

func (s *LocalSlots) release(userID model.ID) {
	s.mu.Lock()
	defer s.mu.Unlock()
	if s.streams[userID] <= 1 {
		delete(s.streams, userID)
		return
	}
	s.streams[userID]--
}

// Open reports how many slots are taken, for tests.
func (s *LocalSlots) Open() int {
	s.mu.Lock()
	defer s.mu.Unlock()
	total := 0
	for _, count := range s.streams {
		total += count
	}
	return total
}

// acquireScript keeps one sorted set per account whose members are open
// streams scored by when their lease ends. Expired leases (a crashed
// instance never released them) are dropped before counting, and the key
// itself expires with its newest lease.
var acquireScript = redis.NewScript(`
redis.call('ZREMRANGEBYSCORE', KEYS[1], '-inf', ARGV[1])
if redis.call('ZCARD', KEYS[1]) >= tonumber(ARGV[3]) then
  return 0
end
redis.call('ZADD', KEYS[1], ARGV[2], ARGV[4])
redis.call('PEXPIREAT', KEYS[1], ARGV[2])
return 1
`)

// RedisSlots shares the cap across API instances through Redis. A stream's
// lease outlives the longest stream by a margin, so slots held by an
// instance that died free themselves. When Redis fails, the instance falls
// back to its own count, as the rate limiters do.
type RedisSlots struct {
	client   redis.UniversalClient
	prefix   string
	limit    int
	lease    time.Duration
	fallback *LocalSlots
	now      func() time.Time
}

func NewRedisSlots(client redis.UniversalClient, prefix string, limit int, lease time.Duration) *RedisSlots {
	return &RedisSlots{
		client: client, prefix: prefix, limit: limit, lease: lease,
		fallback: NewLocalSlots(limit), now: time.Now,
	}
}

func (s *RedisSlots) Acquire(ctx context.Context, userID model.ID) (func(), bool) {
	key := s.prefix + userID.Hex()
	member := model.NewID().Hex()
	now := s.now()
	taken, err := acquireScript.Run(ctx, s.client, []string{key},
		strconv.FormatInt(now.UnixMilli(), 10),
		strconv.FormatInt(now.Add(s.lease).UnixMilli(), 10),
		s.limit, member,
	).Int()
	if err != nil {
		slog.WarnContext(ctx, "chat stream slot check in Redis failed; counting on this instance", "error", err)
		return s.fallback.Acquire(ctx, userID)
	}
	if taken == 0 {
		return nil, false
	}
	var once sync.Once
	return func() {
		once.Do(func() {
			// The request context has ended by now; the release must still run.
			releaseCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), 2*time.Second)
			defer cancel()
			if err := s.client.ZRem(releaseCtx, key, member).Err(); err != nil {
				slog.WarnContext(ctx, "chat stream slot release failed; its lease will expire", "error", err)
			}
		})
	}, true
}
