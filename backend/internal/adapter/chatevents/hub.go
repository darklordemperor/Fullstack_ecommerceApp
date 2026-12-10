// Package chatevents delivers "conversation changed" events to open chats:
// Hub within one API instance, Redis across instances.
package chatevents

import (
	"context"
	"sync"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

var _ domain.ChatEvents = (*Hub)(nil)

// Hub fans events out to the subscribers on this API instance.
type Hub struct {
	mu     sync.Mutex
	subs   map[model.ID]map[chan struct{}]struct{}
	closed bool
}

func NewHub() *Hub {
	return &Hub{subs: map[model.ID]map[chan struct{}]struct{}{}}
}

// Publish wakes every subscriber of the conversation on this instance.
func (h *Hub) Publish(_ context.Context, conversationID model.ID) {
	h.notify(conversationID)
}

func (h *Hub) notify(conversationID model.ID) {
	h.mu.Lock()
	defer h.mu.Unlock()
	for ch := range h.subs[conversationID] {
		// A full buffer already holds a pending wake-up: changes coalesce.
		select {
		case ch <- struct{}{}:
		default:
		}
	}
}

func (h *Hub) Subscribe(_ context.Context, conversationID model.ID) (<-chan struct{}, func()) {
	ch := make(chan struct{}, 1)
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.closed {
		close(ch)
		return ch, func() {}
	}
	if h.subs[conversationID] == nil {
		h.subs[conversationID] = map[chan struct{}]struct{}{}
	}
	h.subs[conversationID][ch] = struct{}{}
	return ch, func() {
		h.mu.Lock()
		defer h.mu.Unlock()
		if _, ok := h.subs[conversationID][ch]; !ok {
			return
		}
		delete(h.subs[conversationID], ch)
		if len(h.subs[conversationID]) == 0 {
			delete(h.subs, conversationID)
		}
		close(ch)
	}
}

// Close ends every subscription, so open event streams return and the HTTP
// server can shut down.
func (h *Hub) Close() {
	h.mu.Lock()
	defer h.mu.Unlock()
	if h.closed {
		return
	}
	h.closed = true
	for _, chans := range h.subs {
		for ch := range chans {
			close(ch)
		}
	}
	h.subs = map[model.ID]map[chan struct{}]struct{}{}
}

// Run waits for shutdown, then closes the hub. It runs as an app worker:
// workers stop before the HTTP server drains its connections.
func (h *Hub) Run(ctx context.Context) {
	<-ctx.Done()
	h.Close()
}
