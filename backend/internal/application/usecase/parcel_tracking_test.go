package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type parcelStore struct {
	domain.OrderRepository
	due       []model.Order
	saved     map[model.ID]int
	delivered []model.ID
	moved     bool // the seller marked it delivered first
}

func (s *parcelStore) ClaimShippedParcel(context.Context, []string, time.Time) (*model.Order, error) {
	if len(s.due) == 0 {
		return nil, nil
	}
	order := s.due[0]
	s.due = s.due[1:]
	return &order, nil
}

func (s *parcelStore) SaveParcelEvents(_ context.Context, id model.ID, events []model.ParcelEvent) error {
	s.saved[id] = len(events)
	return nil
}

func (s *parcelStore) FindBySellerAndID(_ context.Context, sellerID, id model.ID) (*model.Order, error) {
	return &model.Order{ID: id, SellerID: sellerID}, nil
}

func (s *parcelStore) UpdateFulfillment(_ context.Context, id, _ model.ID, _, _, _, _ string) (bool, error) {
	if s.moved {
		return false, nil
	}
	s.delivered = append(s.delivered, id)
	return true, nil
}

type parcelTx struct{ domain.TransactionManager }

func (parcelTx) WithinTransaction(ctx context.Context, fn func(context.Context) error) error {
	return fn(ctx)
}

type scriptedTracker map[string][]model.ParcelEvent

func (scriptedTracker) Carriers() []string { return []string{"Demo Express"} }

func (t scriptedTracker) Track(_ context.Context, parcel model.Parcel) ([]model.ParcelEvent, error) {
	events, ok := t[parcel.Number]
	if !ok {
		return nil, errors.New("carrier does not answer")
	}
	return events, nil
}

type noWork struct{}

func (noWork) Polled(string) {}

func (noWork) Started(ctx context.Context, _ string) (context.Context, func(error)) {
	return ctx, func(error) {}
}

func TestParcelTrackingSavesStepsAndDelivers(t *testing.T) {
	at := time.Date(2026, 12, 23, 9, 0, 0, 0, time.UTC)
	moving := model.ParcelEvent{Status: model.ParcelInTransit, At: at}
	arrived := model.ParcelEvent{Status: model.ParcelDelivered, At: at.Add(time.Hour)}
	store := &parcelStore{saved: map[model.ID]int{}, due: []model.Order{
		{ID: "broken", TrackingNumber: "?"},
		{ID: "moving", TrackingNumber: "A"},
		{ID: "known", TrackingNumber: "A", ParcelEvents: []model.ParcelEvent{moving}},
		{ID: "arrived", TrackingNumber: "B"},
	}}
	tracker := scriptedTracker{"A": {moving}, "B": {moving, arrived}}
	worker := NewParcelTrackingWorker(store, tracker, NewOrderUsecase(store, nil, parcelTx{}), time.Minute, noWork{})
	checked, err := worker.Check(t.Context())
	if err != nil || checked != 4 {
		t.Fatalf("checked %d, %v: one silent carrier must not stop the others", checked, err)
	}
	if len(store.saved) != 2 || store.saved["moving"] != 1 || store.saved["arrived"] != 1 {
		t.Errorf("saved %v, want new steps only and no delivered step", store.saved)
	}
	if len(store.delivered) != 1 || store.delivered[0] != "arrived" {
		t.Errorf("delivered %v", store.delivered)
	}

	store.moved = true
	if err := worker.follow(t.Context(), model.Order{ID: "late", TrackingNumber: "B"}); err != nil {
		t.Errorf("the seller was faster: %v", err)
	}
}
