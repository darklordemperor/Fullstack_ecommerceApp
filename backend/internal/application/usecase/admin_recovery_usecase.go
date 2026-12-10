package usecase

import (
	"context"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ReservationReconciler settles one checkout's held reservations.
type ReservationReconciler interface {
	Reconcile(ctx context.Context, checkoutID model.ID, now time.Time) (string, error)
}

// WithRecovery enables the admin recovery tools: listing and replaying
// outbox events that stopped being delivered, and reconciling stuck stock
// reservations.
func (u *AdminUsecase) WithRecovery(
	outbox domain.NotificationOutboxAdminRepository,
	reservations ReservationReconciler,
) *AdminUsecase {
	u.outbox = outbox
	u.reconciler = reservations
	return u
}

// OutboxEvents lists dead-lettered (default) or failing outbox events.
func (u *AdminUsecase) OutboxEvents(
	ctx context.Context,
	status string,
	page model.PageRequest,
) (*model.AdminOutboxEventPage, error) {
	if status == "" {
		status = model.NotificationOutboxDead
	}
	if status != model.NotificationOutboxDead && status != model.NotificationOutboxFailed {
		return nil, domain.ErrInvalidAdminQuery
	}
	if u.outbox == nil {
		return nil, domain.ErrForbidden
	}
	return u.outbox.PageByStatus(ctx, status, page)
}

// ReplayOutboxEventAs makes a dead or failing event deliverable now, with a
// fresh set of attempts. Delivery is idempotent per recipient (dedupe keys),
// so a replay never notifies anyone twice.
func (u *AdminUsecase) ReplayOutboxEventAs(
	ctx context.Context,
	actor model.AdminActor,
	eventID model.ID,
) error {
	if u.outbox == nil {
		return domain.ErrForbidden
	}
	return u.auditMutation(ctx, actor, "outbox_event.replayed", "notification_outbox", eventID, nil,
		func(writeCtx context.Context) error {
			replayed, err := u.outbox.Replay(writeCtx, eventID)
			if err != nil {
				return err
			}
			if !replayed {
				return domain.ErrNotFound
			}
			return nil
		})
}

// ReconcileReservationAs settles a checkout's stuck reservations and audits
// the outcome. The provider call of an expiry cannot sit inside the audit
// transaction, so the audit entry is written after the outcome is known.
func (u *AdminUsecase) ReconcileReservationAs(
	ctx context.Context,
	actor model.AdminActor,
	checkoutID model.ID,
) (string, error) {
	if u.reconciler == nil {
		return "", domain.ErrForbidden
	}
	outcome, err := u.reconciler.Reconcile(ctx, checkoutID, time.Now().UTC())
	if err != nil {
		return "", err
	}
	err = u.auditMutation(ctx, actor, "reservation.reconciled", "checkout", checkoutID,
		map[string]string{"outcome": outcome},
		func(context.Context) error { return nil })
	return outcome, err
}
