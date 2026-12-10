package chatevents

import (
	"context"
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func received(ch <-chan struct{}) bool {
	select {
	case _, open := <-ch:
		return open
	case <-time.After(200 * time.Millisecond):
		return false
	}
}

func TestHubWakesOnlyTheConversationsSubscribers(t *testing.T) {
	hub := NewHub()
	ctx := context.Background()
	first, second := model.NewID(), model.NewID()
	a, stopA := hub.Subscribe(ctx, first)
	defer stopA()
	b, stopB := hub.Subscribe(ctx, first)
	defer stopB()
	other, stopOther := hub.Subscribe(ctx, second)
	defer stopOther()

	hub.Publish(ctx, first)
	if !received(a) || !received(b) {
		t.Fatal("both subscribers of the conversation must wake")
	}
	if received(other) {
		t.Fatal("another conversation's subscriber must not wake")
	}
}

func TestHubCoalescesAndUnsubscribes(t *testing.T) {
	hub := NewHub()
	ctx := context.Background()
	id := model.NewID()
	ch, stop := hub.Subscribe(ctx, id)
	// Three changes before the reader looks are one wake-up.
	hub.Publish(ctx, id)
	hub.Publish(ctx, id)
	hub.Publish(ctx, id)
	if !received(ch) {
		t.Fatal("expected a wake-up")
	}
	if received(ch) {
		t.Fatal("changes before a read must coalesce into one wake-up")
	}
	stop()
	stop() // twice is harmless
	if _, open := <-ch; open {
		t.Fatal("unsubscribing must close the channel")
	}
	hub.Publish(ctx, id) // no subscribers left: no panic
}

func TestHubCloseEndsEveryStream(t *testing.T) {
	hub := NewHub()
	ctx, cancel := context.WithCancel(context.Background())
	ch, stop := hub.Subscribe(ctx, model.NewID())
	done := make(chan struct{})
	go func() {
		hub.Run(ctx)
		close(done)
	}()
	cancel()
	<-done
	if _, open := <-ch; open {
		t.Fatal("shutdown must close open subscriptions")
	}
	stop() // after Close: harmless
	late, _ := hub.Subscribe(context.Background(), model.NewID())
	if _, open := <-late; open {
		t.Fatal("a subscription after shutdown must be closed at once")
	}
}
