package handler

import (
	"context"
	"testing"

	"ecommerce/backend/internal/adapter/chatevents"
	"ecommerce/backend/internal/domain/model"
)

func TestChatStreamsPerUserAreCapped(t *testing.T) {
	slots := chatevents.NewLocalSlots(MaxChatStreamsPerUser)
	h := NewChatHandler(nil).WithStreamSlots(slots)
	ctx := context.Background()
	user, other := model.NewID(), model.NewID()
	releases := make([]func(), 0, MaxChatStreamsPerUser)
	for range MaxChatStreamsPerUser {
		release, ok := h.streams.Acquire(ctx, user)
		if !ok {
			t.Fatal("a stream within the cap was refused")
		}
		releases = append(releases, release)
	}
	if _, ok := h.streams.Acquire(ctx, user); ok {
		t.Fatalf("stream %d was allowed", MaxChatStreamsPerUser+1)
	}
	if release, ok := h.streams.Acquire(ctx, other); !ok {
		t.Fatal("another user's stream was refused")
	} else {
		release()
	}
	releases[0]()
	releases[0]() // a second release must not free another stream's slot
	reopened, ok := h.streams.Acquire(ctx, user)
	if !ok {
		t.Fatal("a closed stream did not free its slot")
	}
	if _, ok := h.streams.Acquire(ctx, user); ok {
		t.Fatal("a double release freed an extra slot")
	}
	reopened()
	for _, release := range releases[1:] {
		release()
	}
	if open := slots.Open(); open != 0 {
		t.Fatalf("%d slots left after every stream closed", open)
	}
}
