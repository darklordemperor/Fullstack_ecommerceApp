// Package parcel holds carriers whose parcels are followed automatically.
package parcel

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// FakeCarrier is the name sellers choose to have the fake follow a parcel.
const FakeCarrier = "Demo Express"

// Fake is a carrier for development: it delivers every parcel a fixed time
// after it was shipped. It calls nobody. Production rejects it, because it
// would mark real orders as delivered.
type Fake struct {
	deliverAfter time.Duration
	now          func() time.Time
}

var _ domain.ParcelTracker = (*Fake)(nil)

func NewFake(deliverAfter time.Duration) *Fake {
	return &Fake{deliverAfter: deliverAfter, now: time.Now}
}

func (*Fake) Carriers() []string { return []string{FakeCarrier} }

// Track returns the steps the parcel has reached by now, oldest first.
func (f *Fake) Track(_ context.Context, parcel model.Parcel) ([]model.ParcelEvent, error) {
	var events []model.ParcelEvent
	for _, step := range []struct {
		status string
		after  time.Duration
	}{
		{model.ParcelPickedUp, 0},
		{model.ParcelInTransit, f.deliverAfter / 4},
		{model.ParcelOutForDelivery, f.deliverAfter * 3 / 4},
		{model.ParcelDelivered, f.deliverAfter},
	} {
		at := parcel.ShippedAt.Add(step.after)
		if at.After(f.now()) {
			break
		}
		events = append(events, model.ParcelEvent{Status: step.status, At: at.UTC()})
	}
	return events, nil
}
