package handler

import (
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestChatStreamsPerUserAreCapped(t *testing.T) {
	h := NewChatHandler(nil)
	user, other := model.NewID(), model.NewID()
	releases := make([]func(), 0, MaxChatStreamsPerUser)
	for range MaxChatStreamsPerUser {
		release, ok := h.openStream(user)
		if !ok {
			t.Fatal("a stream within the cap was refused")
		}
		releases = append(releases, release)
	}
	if _, ok := h.openStream(user); ok {
		t.Fatalf("stream %d was allowed", MaxChatStreamsPerUser+1)
	}
	if release, ok := h.openStream(other); !ok {
		t.Fatal("another user's stream was refused")
	} else {
		release()
	}
	releases[0]()
	if release, ok := h.openStream(user); !ok {
		t.Fatal("a closed stream did not free its slot")
	} else {
		release()
	}
	for _, release := range releases[1:] {
		release()
	}
	if len(h.streams) != 0 {
		t.Fatalf("slots left after every stream closed: %v", h.streams)
	}
}
