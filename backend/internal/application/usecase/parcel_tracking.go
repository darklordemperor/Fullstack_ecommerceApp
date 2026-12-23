package usecase

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// parcelBatchSize bounds one sweep; a full batch sweeps again at once.
const parcelBatchSize = 100

// ParcelTrackingWorker asks the carriers where shipped parcels are. It keeps
// the steps for the customer and marks the order delivered as its seller
// would. Parcels of other carriers stay the seller's to update.
type ParcelTrackingWorker struct {
	parcels  domain.ParcelRepository
	tracker  domain.ParcelTracker
	orders   *OrderUsecase
	interval time.Duration
	work     WorkObserver
}

func NewParcelTrackingWorker(
	parcels domain.ParcelRepository,
	tracker domain.ParcelTracker,
	orders *OrderUsecase,
	interval time.Duration,
	observer WorkObserver,
) *ParcelTrackingWorker {
	if interval <= 0 {
		interval = 30 * time.Second
	}
	return &ParcelTrackingWorker{
		parcels: parcels, tracker: tracker, orders: orders, interval: interval, work: observer,
	}
}

// Check asks about one batch of parcels and returns how many it held. Each
// is claimed first: instances share the work, and a parcel whose carrier does
// not answer waits for the next sweep instead of holding up the others.
func (w *ParcelTrackingWorker) Check(ctx context.Context) (int, error) {
	due := time.Now().UTC().Add(-w.interval)
	for checked := range parcelBatchSize {
		order, err := w.parcels.ClaimShippedParcel(ctx, w.tracker.Carriers(), due)
		if err != nil {
			return checked, err
		}
		w.work.Polled(WorkerParcelTracking)
		if order == nil {
			return checked, nil
		}
		itemCtx, done := w.work.Started(ctx, WorkerParcelTracking)
		err = w.follow(itemCtx, *order)
		done(err)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(itemCtx, "parcel tracking failed", "order_id", order.ID.Hex(), "error", err)
		}
	}
	return parcelBatchSize, nil
}

func (w *ParcelTrackingWorker) follow(ctx context.Context, order model.Order) error {
	parcel := model.Parcel{Carrier: order.TrackingCarrier, Number: order.TrackingNumber, ShippedAt: order.UpdatedAt}
	if order.ShippedAt != nil {
		parcel.ShippedAt = *order.ShippedAt
	}
	events, err := w.tracker.Track(ctx, parcel)
	if err != nil {
		return fmt.Errorf("ask %s: %w", parcel.Carrier, err)
	}
	// The order's own "delivered" step says it already.
	arrived := func(event model.ParcelEvent) bool { return event.Status == model.ParcelDelivered }
	delivered := slices.ContainsFunc(events, arrived)
	events = slices.DeleteFunc(events, arrived)
	same := func(a, b model.ParcelEvent) bool { return a.Status == b.Status && a.At.Equal(b.At) }
	if len(events) > 0 && !slices.EqualFunc(events, order.ParcelEvents, same) {
		if err := w.parcels.SaveParcelEvents(ctx, order.ID, events); err != nil {
			return fmt.Errorf("save parcel steps: %w", err)
		}
	}
	if !delivered {
		return nil
	}
	err = w.orders.UpdateFulfillment(ctx, order.SellerID, order.ID,
		model.FulfillmentRequest{Status: model.OrderStatusDelivered})
	if errors.Is(err, ErrInvalidOrderTransition) {
		return nil // The seller marked it delivered first.
	}
	return err
}

// Run checks on the interval until ctx ends.
func (w *ParcelTrackingWorker) Run(ctx context.Context) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		checked, err := w.Check(ctx)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, "parcel tracking sweep failed", "error", err)
		}
		delay := w.interval
		if checked == parcelBatchSize {
			delay = 0
		}
		timer.Reset(delay)
	}
}
