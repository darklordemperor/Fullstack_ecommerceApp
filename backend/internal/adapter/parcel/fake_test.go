package parcel

import (
	"testing"
	"time"

	"ecommerce/backend/internal/domain/model"
)

func TestFakeDeliversAfterItsTime(t *testing.T) {
	shipped := time.Date(2026, 12, 23, 9, 0, 0, 0, time.UTC)
	fake := NewFake(40 * time.Minute)
	for _, tt := range []struct {
		after time.Duration
		want  string
		steps int
	}{
		{0, model.ParcelPickedUp, 1},
		{10 * time.Minute, model.ParcelInTransit, 2},
		{39 * time.Minute, model.ParcelOutForDelivery, 3},
		{40 * time.Minute, model.ParcelDelivered, 4},
	} {
		fake.now = func() time.Time { return shipped.Add(tt.after) }
		events, err := fake.Track(t.Context(), model.Parcel{ShippedAt: shipped})
		if err != nil || len(events) != tt.steps || events[len(events)-1].Status != tt.want {
			t.Errorf("after %s: %+v, %v; want %d steps up to %s", tt.after, events, err, tt.steps, tt.want)
		}
	}
}
