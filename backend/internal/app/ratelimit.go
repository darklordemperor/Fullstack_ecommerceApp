package app

import (
	"context"
	"log/slog"
	"time"

	"ecommerce/backend/internal/adapter/chatevents"
	"ecommerce/backend/internal/adapter/http/middleware"
	"ecommerce/backend/internal/adapter/redisratelimit"
	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/platform/config"
)

// rateLimitKeyPrefix namespaces the limiter's Redis keys.
const rateLimitKeyPrefix = "ratelimit:"

// newSharedRateLimits connects the limiters to Redis when
// RATE_LIMIT_REDIS_URL is set, so every API instance shares one bucket per
// client IP and per account. Without it the limits are per instance. A bad URL
// fails startup; an unreachable server is only logged, because the limiters
// fall back to per-instance buckets while Redis is down.
func newSharedRateLimits(cfg config.Config) (middleware.SharedBuckets, func(), error) {
	if cfg.RateLimitRedisURL == "" {
		slog.Info("rate limits are per instance; set RATE_LIMIT_REDIS_URL to share them")
		return nil, func() {}, nil
	}
	client, err := redisratelimit.Connect(cfg.RateLimitRedisURL)
	if err != nil {
		return nil, nil, err
	}
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Second)
	defer cancel()
	if err := client.Ping(ctx).Err(); err != nil {
		slog.Warn("rate-limit Redis is not reachable yet; using per-instance limits until it is",
			"error", err)
	} else {
		slog.Info("rate limits are shared through Redis")
	}
	closeClient := func() {
		if err := client.Close(); err != nil {
			slog.Error("rate-limit Redis close failed", "error", err)
		}
	}
	return redisratelimit.New(client, rateLimitKeyPrefix), closeClient, nil
}

// chatEventsKeyPrefix namespaces the chat event channels in Redis.
const chatEventsKeyPrefix = "chat-events:"

// newChatEvents shares chat events through Redis when a URL is configured,
// else keeps them within this instance. run must be started as a worker:
// it closes open event streams when shutdown begins.
func newChatEvents(cfg config.Config) (domain.ChatEvents, func(context.Context), func(), error) {
	if cfg.ChatEventsRedisURL == "" {
		slog.Info("chat events stay within this instance; set CHAT_EVENTS_REDIS_URL to share them")
		hub := chatevents.NewHub()
		return hub, hub.Run, func() {}, nil
	}
	client, err := redisratelimit.Connect(cfg.ChatEventsRedisURL)
	if err != nil {
		return nil, nil, nil, err
	}
	events := chatevents.NewRedis(client, chatEventsKeyPrefix)
	closeClient := func() {
		if err := client.Close(); err != nil {
			slog.Error("chat events Redis close failed", "error", err)
		}
	}
	return events, events.Run, closeClient, nil
}
