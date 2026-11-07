package usecase

import (
	"context"
	"fmt"
	"log/slog"
	"math"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type NotificationFanoutWorker struct {
	outbox        domain.NotificationOutboxRepository
	notifications domain.NotificationRepository
	profiles      domain.SellerProfileRepository
	products      domain.ProductRepository
	coupons       domain.CouponRepository
	workerID      string
	observer      func(string)
}

func NewNotificationFanoutWorker(
	outbox domain.NotificationOutboxRepository,
	notifications domain.NotificationRepository,
	profiles domain.SellerProfileRepository,
	products domain.ProductRepository,
	coupons domain.CouponRepository,
	workerID string,
) *NotificationFanoutWorker {
	return &NotificationFanoutWorker{
		outbox:        outbox,
		notifications: notifications,
		profiles:      profiles,
		products:      products,
		coupons:       coupons,
		workerID:      workerID,
	}
}

func (w *NotificationFanoutWorker) WithObserver(
	observer func(result string),
) *NotificationFanoutWorker {
	w.observer = observer
	return w
}

func (w *NotificationFanoutWorker) observe(result string) {
	if w.observer != nil {
		w.observer(result)
	}
}

func (w *NotificationFanoutWorker) Run(ctx context.Context) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		delay := 2 * time.Second
		event, err := w.outbox.Claim(ctx, w.workerID, 2*time.Minute)
		if err != nil {
			slog.Error("notification fanout claim failed", "error", err)
			delay = 5 * time.Second
		} else {
			w.observe("poll")
		}
		if err == nil && event != nil {
			delay = 0
			if err := w.deliver(ctx, event); err != nil {
				w.observe("failed")
				retrySeconds := math.Min(math.Pow(2, float64(event.Attempts)), 300)
				retryAt := time.Now().UTC().Add(time.Duration(retrySeconds) * time.Second)
				slog.Warn("notification fanout delivery failed",
					"event_key", event.EventKey,
					"seller_id", event.SellerID.Hex(),
					"attempt", event.Attempts,
					"retry_at", retryAt,
					"error", err)
				if failErr := w.outbox.Fail(
					ctx, event.ID, w.workerID, err.Error(), retryAt,
				); failErr != nil {
					slog.Error("notification fanout retry scheduling failed",
						"event_key", event.EventKey, "error", failErr)
				}
			} else if err := w.outbox.Complete(
				ctx, event.ID, w.workerID,
			); err != nil {
				slog.Error("notification fanout completion failed",
					"event_key", event.EventKey, "error", err)
			} else {
				w.observe("completed")
				slog.Info("notification fanout completed",
					"event_key", event.EventKey,
					"seller_id", event.SellerID.Hex(),
					"attempt", event.Attempts)
			}
		}
		timer.Reset(delay)
	}
}

func (w *NotificationFanoutWorker) deliver(
	ctx context.Context,
	event *model.NotificationOutboxEvent,
) error {
	valid, err := w.targetStillPublished(ctx, event)
	if err != nil {
		return err
	}
	if !valid {
		return nil
	}
	var afterID model.ID
	for {
		userIDs, err := w.profiles.ListFollowerIDs(
			ctx, event.SellerID, afterID, 500,
		)
		if err != nil {
			return err
		}
		if len(userIDs) == 0 {
			return nil
		}
		notifications := make([]model.AppNotification, 0, len(userIDs))
		for _, userID := range userIDs {
			notifications = append(notifications, model.AppNotification{
				UserID:    userID,
				Type:      event.Type,
				Title:     event.Title,
				Body:      event.Body,
				Data:      event.Data,
				DedupeKey: event.EventKey + ":" + userID.Hex(),
			})
		}
		if err := w.notifications.CreateMany(ctx, notifications); err != nil {
			return err
		}
		if len(userIDs) < 500 {
			return nil
		}
		afterID = userIDs[len(userIDs)-1]
	}
}

func (w *NotificationFanoutWorker) targetStillPublished(
	ctx context.Context,
	event *model.NotificationOutboxEvent,
) (bool, error) {
	profile, err := w.profiles.FindBySellerID(ctx, event.SellerID)
	if err != nil {
		return false, err
	}
	if profile == nil || profile.Status != model.SellerProfileStatusActive {
		return false, nil
	}
	switch event.Type {
	case model.NotificationTypeProduct:
		id, err := model.IDFromHex(event.Data["product_id"])
		if err != nil {
			return false, fmt.Errorf("invalid product target: %w", err)
		}
		product, err := w.products.FindByID(ctx, id)
		return product != nil, err
	case model.NotificationTypeVoucher:
		id, err := model.IDFromHex(event.Data["coupon_id"])
		if err != nil {
			return false, fmt.Errorf("invalid coupon target: %w", err)
		}
		coupon, err := w.coupons.FindByID(ctx, id)
		if err != nil || coupon == nil {
			return false, err
		}
		now := time.Now().UTC()
		return coupon.Active && !now.Before(coupon.StartsAt) &&
			now.Before(coupon.EndsAt), nil
	default:
		return true, nil
	}
}
