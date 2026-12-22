package chatevents

import (
	"context"
	"log/slog"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"github.com/redis/go-redis/v9"
)

var _ domain.ChatEvents = (*Redis)(nil)

// Redis shares events between API instances: Publish goes to a Redis
// channel, and Run forwards every instance's events to this instance's Hub
// over one pattern subscription.
type Redis struct {
	hub    *Hub
	client redis.UniversalClient
	prefix string
}

func NewRedis(client redis.UniversalClient, prefix string) *Redis {
	return &Redis{hub: NewHub(), client: client, prefix: prefix}
}

func (r *Redis) Publish(ctx context.Context, conversationID model.ID) {
	if err := r.client.Publish(ctx, r.prefix+conversationID.Hex(), "changed").Err(); err != nil {
		// Redis is down: this instance's chats still hear about it.
		slog.WarnContext(ctx, "chat event publish failed; delivering on this instance only", "error", err)
		r.hub.notify(conversationID)
	}
}

func (r *Redis) Subscribe(ctx context.Context, conversationID model.ID) (<-chan struct{}, func()) {
	return r.hub.Subscribe(ctx, conversationID)
}

// Run forwards events from Redis until ctx ends, then closes the hub.
func (r *Redis) Run(ctx context.Context) {
	defer r.hub.Close()
	for ctx.Err() == nil {
		pubsub := r.client.PSubscribe(ctx, r.prefix+"*")
		r.forward(ctx, pubsub.Channel())
		if err := pubsub.Close(); err != nil {
			slog.WarnContext(ctx, "chat event subscription close failed", "error", err)
		}
		select {
		case <-ctx.Done():
		case <-time.After(time.Second):
		}
	}
}

func (r *Redis) forward(ctx context.Context, messages <-chan *redis.Message) {
	for {
		select {
		case <-ctx.Done():
			return
		case message, ok := <-messages:
			if !ok {
				return
			}
			id, err := model.IDFromHex(strings.TrimPrefix(message.Channel, r.prefix))
			if err != nil {
				continue
			}
			r.hub.notify(id)
		}
	}
}
