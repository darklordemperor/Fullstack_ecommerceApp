package usecase

import "context"

// Background workers, as they appear in metrics and traces.
const (
	WorkerCartReminder        = "cart_reminder"
	WorkerExpiryReminder      = "expiry_reminder"
	WorkerLoyaltyPoints       = "loyalty_points"
	WorkerLowStock            = "low_stock_notification"
	WorkerNotificationFanout  = "notification_fanout"
	WorkerOrderEmail          = "order_email"
	WorkerParcelTracking      = "parcel_tracking"
	WorkerPushDelivery        = "push_delivery"
	WorkerRefundReconcile     = "refund_reconciliation"
	WorkerReservationExpiry   = "reservation_expiry"
	WorkerRestockNotification = "restock_notification"
	WorkerShipAlert           = "ship_alert"
	WorkerReviewReminder      = "review_reminder"
	WorkerProductSchedule     = "product_schedule"
	WorkerSalesProjection     = "sales_projection"
)

// WorkObserver watches background workers, so metrics and traces stay
// outside the use cases.
type WorkObserver interface {
	// Polled reports that the worker looked for work and could read it.
	Polled(worker string)
	// Started wraps one item of work (an event, a push, a checkout): the
	// item runs with the returned context, and done takes its outcome.
	Started(ctx context.Context, worker string) (itemCtx context.Context, done func(error))
}

type unobserved struct{}

func (unobserved) Polled(string) {}

func (unobserved) Started(ctx context.Context, _ string) (context.Context, func(error)) {
	return ctx, func(error) {}
}
