package usecase

import (
	"context"
	"fmt"
	"log/slog"
	"math"
	"strconv"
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
	wishlists     WishlisterLister
	flashSales    FlashSaleFinder
	sellers       SellerFinder
	news          domain.ShopNewsRepository
	newsOff       ShopNewsPreferences
	workerID      string
	observer      func(string)
	work          WorkObserver
}

// WishlisterLister pages the customers who wishlisted a product.
type WishlisterLister interface {
	ListWishlisterIDs(ctx context.Context, productID, afterID model.ID, limit int) ([]model.ID, error)
}

// FlashSaleFinder reads a flash sale to check it is still running.
type FlashSaleFinder interface {
	FindByID(ctx context.Context, id model.ID) (*model.FlashSale, error)
}

// SellerFinder reads the seller's account to check it can still sell.
type SellerFinder interface {
	FindByID(ctx context.Context, id model.ID) (*model.User, error)
}

// ShopNewsPreferences says which customers switched shop news off.
type ShopNewsPreferences interface {
	ShopNewsOff(ctx context.Context, userIDs []model.ID) (map[model.ID]bool, error)
}

// WithShopNews delivers shop news to followers who want it. Without it those
// events complete unsent.
func (w *NotificationFanoutWorker) WithShopNews(
	news domain.ShopNewsRepository, preferences ShopNewsPreferences,
) *NotificationFanoutWorker {
	w.news, w.newsOff = news, preferences
	return w
}

// WithWishlistAudience delivers price-drop and flash-sale events to the
// product's wishlisters. Without it those events complete unsent.
func (w *NotificationFanoutWorker) WithWishlistAudience(
	wishlists WishlisterLister,
	flashSales FlashSaleFinder,
	sellers SellerFinder,
) *NotificationFanoutWorker {
	w.wishlists, w.flashSales, w.sellers = wishlists, flashSales, sellers
	return w
}

// isWishlistEvent reports events addressed to a product's wishlisters
// rather than the shop's followers.
func isWishlistEvent(eventType string) bool {
	return eventType == model.NotificationTypePriceDrop || eventType == model.NotificationTypeWishlistFlashSale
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
		work:          unobserved{},
	}
}

func (w *NotificationFanoutWorker) WithObserver(
	observer func(result string),
) *NotificationFanoutWorker {
	w.observer = observer
	return w
}

// WithWorkObserver reports each delivered event to metrics and traces.
func (w *NotificationFanoutWorker) WithWorkObserver(observer WorkObserver) *NotificationFanoutWorker {
	w.work = observer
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
			slog.ErrorContext(ctx, "notification fanout claim failed", "error", err)
			delay = 5 * time.Second
		} else {
			w.observe("poll")
			w.work.Polled(WorkerNotificationFanout)
		}
		if err == nil && event != nil {
			delay = 0
			w.handle(ctx, event)
		}
		timer.Reset(delay)
	}
}

// handle delivers one claimed event and completes it or schedules a retry.
func (w *NotificationFanoutWorker) handle(ctx context.Context, event *model.NotificationOutboxEvent) {
	ctx, done := w.work.Started(ctx, WorkerNotificationFanout)
	err := w.deliver(ctx, event)
	defer func() { done(err) }()
	if err != nil {
		w.recordFailure(ctx, event, err)
		return
	}
	if err = w.outbox.Complete(ctx, event.ID, w.workerID); err != nil {
		slog.ErrorContext(ctx, "notification fanout completion failed",
			"event_key", event.EventKey, "error", err)
		return
	}
	w.observe("completed")
	slog.InfoContext(ctx, "notification fanout completed",
		"event_key", event.EventKey,
		"seller_id", event.SellerID.Hex(),
		"attempt", event.Attempts)
}

// notificationOutboxMaxAttempts is how many deliveries an event gets before
// it is dead-lettered. With the doubling backoff (capped at five minutes)
// ten attempts span about fifteen minutes, which covers a short database or
// dependency outage without retrying a broken event forever.
const notificationOutboxMaxAttempts = 10

// recordFailure schedules the next attempt with exponential backoff, or
// dead-letters the event once it has used its attempts.
func (w *NotificationFanoutWorker) recordFailure(
	ctx context.Context,
	event *model.NotificationOutboxEvent,
	cause error,
) {
	if event.Attempts >= notificationOutboxMaxAttempts {
		w.observe("dead")
		slog.ErrorContext(ctx, "notification fanout event dead-lettered",
			"event_key", event.EventKey,
			"seller_id", event.SellerID.Hex(),
			"attempt", event.Attempts,
			"error", cause)
		if err := w.outbox.DeadLetter(ctx, event.ID, w.workerID, cause.Error()); err != nil {
			slog.ErrorContext(ctx, "notification fanout dead-lettering failed",
				"event_key", event.EventKey, "error", err)
		}
		return
	}
	w.observe("failed")
	retrySeconds := math.Min(math.Pow(2, float64(event.Attempts)), 300)
	retryAt := time.Now().UTC().Add(time.Duration(retrySeconds) * time.Second)
	slog.WarnContext(ctx, "notification fanout delivery failed",
		"event_key", event.EventKey,
		"seller_id", event.SellerID.Hex(),
		"attempt", event.Attempts,
		"retry_at", retryAt,
		"error", cause)
	if err := w.outbox.Fail(ctx, event.ID, w.workerID, cause.Error(), retryAt); err != nil {
		slog.ErrorContext(ctx, "notification fanout retry scheduling failed",
			"event_key", event.EventKey, "error", err)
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
	audience := func(afterID model.ID) ([]model.ID, error) {
		return w.profiles.ListFollowerIDs(ctx, event.SellerID, afterID, 500)
	}
	dedupeKey := func(userID model.ID) string { return event.EventKey + ":" + userID.Hex() }
	if isWishlistEvent(event.Type) {
		if w.wishlists == nil {
			return nil
		}
		productID, err := model.IDFromHex(event.Data["product_id"])
		if err != nil {
			return fmt.Errorf("invalid product target: %w", err)
		}
		audience = func(afterID model.ID) ([]model.ID, error) {
			return w.wishlists.ListWishlisterIDs(ctx, productID, afterID, 500)
		}
		if event.Type == model.NotificationTypePriceDrop {
			// One price-drop alert per product and day, however many cuts.
			dedupeKey = func(userID model.ID) string {
				return "price_drop:" + productID.Hex() + ":" + event.Data["drop_date"] + ":" + userID.Hex()
			}
		}
	}
	var afterID model.ID
	for {
		userIDs, err := audience(afterID)
		if err != nil {
			return err
		}
		if len(userIDs) == 0 {
			return nil
		}
		off := map[model.ID]bool{}
		if event.Type == model.NotificationTypeShopNews {
			if off, err = w.newsOff.ShopNewsOff(ctx, userIDs); err != nil {
				return err
			}
		}
		notifications := make([]model.AppNotification, 0, len(userIDs))
		for _, userID := range userIDs {
			if off[userID] {
				continue
			}
			notifications = append(notifications, model.AppNotification{
				UserID:    userID,
				Type:      event.Type,
				Title:     event.Title,
				Body:      event.Body,
				Data:      event.Data,
				DedupeKey: dedupeKey(userID),
			})
		}
		if len(notifications) > 0 {
			if err := w.notifications.CreateMany(ctx, notifications); err != nil {
				return err
			}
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
	if isWishlistEvent(event.Type) {
		// Wishlisters follow the product, not the shop: a seller's shop
		// profile is only created once its storefront is opened, so the
		// product is checked against the seller's account instead.
		if w.sellers == nil {
			return false, nil
		}
		seller, err := w.sellers.FindByID(ctx, event.SellerID)
		if err != nil {
			return false, err
		}
		if seller == nil || seller.Banned || seller.SellerStatus != "approved" {
			return false, nil
		}
	} else {
		profile, err := w.profiles.FindBySellerID(ctx, event.SellerID)
		if err != nil {
			return false, err
		}
		if profile == nil || profile.Status != model.SellerProfileStatusActive {
			return false, nil
		}
	}
	switch event.Type {
	case model.NotificationTypeShopNews:
		if w.news == nil {
			return false, nil
		}
		id, err := model.IDFromHex(event.Data["news_id"])
		if err != nil {
			return false, fmt.Errorf("invalid news target: %w", err)
		}
		news, err := w.news.FindByID(ctx, id)
		return news != nil && news.RemovedAt == nil, err
	case model.NotificationTypeProduct:
		id, err := model.IDFromHex(event.Data["product_id"])
		if err != nil {
			return false, fmt.Errorf("invalid product target: %w", err)
		}
		product, err := w.products.FindByID(ctx, id)
		return product != nil && !product.Hidden, err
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
	case model.NotificationTypePriceDrop:
		// Skipped when the product is gone or hidden, or its price went back up.
		id, err := model.IDFromHex(event.Data["product_id"])
		if err != nil {
			return false, fmt.Errorf("invalid product target: %w", err)
		}
		price, err := strconv.ParseInt(event.Data["price_satang"], 10, 64)
		if err != nil {
			return false, fmt.Errorf("invalid price drop: %w", err)
		}
		product, err := w.products.FindByID(ctx, id)
		if err != nil || product == nil || product.Hidden {
			return false, err
		}
		return product.PriceSatang <= price, nil
	case model.NotificationTypeWishlistFlashSale:
		// Skipped when the sale was cancelled, sold out or already ended.
		if w.flashSales == nil {
			return false, nil
		}
		id, err := model.IDFromHex(event.Data["flash_sale_id"])
		if err != nil {
			return false, fmt.Errorf("invalid flash sale target: %w", err)
		}
		sale, err := w.flashSales.FindByID(ctx, id)
		if err != nil || sale == nil {
			return false, err
		}
		if sale.StatusAt(time.Now().UTC()) != model.FlashSaleStatusActive || sale.RemainingUnits <= 0 {
			return false, nil
		}
		product, err := w.products.FindByID(ctx, sale.ProductID)
		return product != nil && !product.Hidden, err
	default:
		return true, nil
	}
}
