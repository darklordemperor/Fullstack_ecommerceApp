package usecase

import (
	"context"
	"fmt"
	"log/slog"
	"strconv"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// restockProducts is the product lookup restock alerts need.
type restockProducts interface {
	FindByID(ctx context.Context, id model.ID) (*model.Product, error)
	FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error)
}

// RestockAlertUsecase lets customers ask to hear when a sold-out product is
// back, and notifies them once it has stock again. Stock can come back by a
// seller edit or by released reservations, so it is detected by a sweep
// (NotifyRestocked) rather than by hooking each write.
type RestockAlertUsecase struct {
	alerts        domain.RestockAlertRepository
	products      restockProducts
	notifications domain.NotificationRepository
	now           func() time.Time
	work          WorkObserver
}

// WithWorkObserver reports each notified alert to metrics and traces.
func (u *RestockAlertUsecase) WithWorkObserver(observer WorkObserver) *RestockAlertUsecase {
	u.work = observer
	return u
}

func NewRestockAlertUsecase(
	alerts domain.RestockAlertRepository,
	products restockProducts,
	notifications domain.NotificationRepository,
) *RestockAlertUsecase {
	return &RestockAlertUsecase{
		alerts:        alerts,
		products:      products,
		notifications: notifications,
		now:           func() time.Time { return time.Now().UTC() },
		work:          unobserved{},
	}
}

// Subscribe asks for a notification when the sold-out product is back.
// Subscribing again after a notification starts a new cycle.
func (u *RestockAlertUsecase) Subscribe(
	ctx context.Context,
	userID, productID model.ID,
) (*model.RestockAlertStatus, error) {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	if product == nil {
		return nil, domain.ErrNotFound
	}
	if product.Stock > 0 {
		return nil, domain.ErrProductInStock
	}
	alert := &model.RestockAlert{
		UserID:       userID,
		ProductID:    productID,
		SellerID:     product.SellerID,
		Status:       model.RestockAlertWaiting,
		SubscribedAt: u.now(),
	}
	if err := u.alerts.Subscribe(ctx, alert); err != nil {
		return nil, err
	}
	return &model.RestockAlertStatus{Subscribed: true}, nil
}

func (u *RestockAlertUsecase) Unsubscribe(
	ctx context.Context,
	userID, productID model.ID,
) (*model.RestockAlertStatus, error) {
	if err := u.alerts.Unsubscribe(ctx, userID, productID); err != nil {
		return nil, err
	}
	return &model.RestockAlertStatus{Subscribed: false}, nil
}

// Status reports whether the customer waits for the product. An alert that
// was already notified no longer counts.
func (u *RestockAlertUsecase) Status(
	ctx context.Context,
	userID, productID model.ID,
) (*model.RestockAlertStatus, error) {
	alert, err := u.alerts.Find(ctx, userID, productID)
	if err != nil {
		return nil, err
	}
	return &model.RestockAlertStatus{
		Subscribed: alert != nil && alert.Status == model.RestockAlertWaiting,
	}, nil
}

// SellerDemand lists the seller's products customers wait for, most wanted first.
func (u *RestockAlertUsecase) SellerDemand(
	ctx context.Context,
	sellerID model.ID,
	page model.PageRequest,
) ([]model.RestockDemand, model.PageMeta, error) {
	return u.alerts.DemandBySeller(ctx, sellerID, page)
}

// NotifyRestocked notifies up to limit waiting customers whose product has
// stock again and returns how many it notified. The notification is written
// before the alert is marked, with a dedupe key per subscription cycle, so a
// crash in between neither loses nor repeats it.
func (u *RestockAlertUsecase) NotifyRestocked(ctx context.Context, limit int) (int, error) {
	due, err := u.alerts.Due(ctx, limit)
	if err != nil {
		return 0, err
	}
	u.work.Polled(WorkerRestockNotification)
	if len(due) == 0 {
		return 0, nil
	}
	ids := make([]model.ID, 0, len(due))
	for _, alert := range due {
		ids = append(ids, alert.ProductID)
	}
	products, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return 0, err
	}
	names := make(map[model.ID]string, len(products))
	for _, product := range products {
		names[product.ID] = product.Name
	}

	notified := 0
	for _, alert := range due {
		notification := model.AppNotification{
			UserID: alert.UserID,
			Type:   model.NotificationTypeBackInStock,
			Title:  "Back in stock",
			Body:   fmt.Sprintf("%s is available again.", names[alert.ProductID]),
			Data:   map[string]string{"product_id": alert.ProductID.Hex()},
			DedupeKey: "back_in_stock:" + alert.ID.Hex() + ":" +
				strconv.FormatInt(alert.SubscribedAt.UnixNano(), 10),
		}
		itemCtx, done := u.work.Started(ctx, WorkerRestockNotification)
		err := u.notifications.CreateMany(itemCtx, []model.AppNotification{notification})
		if err == nil {
			err = u.alerts.MarkNotified(itemCtx, alert.ID, alert.SubscribedAt, u.now())
		}
		done(err)
		if err != nil {
			return notified, err
		}
		notified++
	}
	return notified, nil
}

// restockAlertBatchSize bounds one sweep; a full batch sweeps again at once.
const restockAlertBatchSize = 100

// RestockAlertWorker runs NotifyRestocked on an interval.
type RestockAlertWorker struct {
	alerts   *RestockAlertUsecase
	interval time.Duration
}

func NewRestockAlertWorker(alerts *RestockAlertUsecase, interval time.Duration) *RestockAlertWorker {
	if interval <= 0 {
		interval = 30 * time.Second
	}
	return &RestockAlertWorker{alerts: alerts, interval: interval}
}

func (w *RestockAlertWorker) Run(ctx context.Context) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		notified, err := w.alerts.NotifyRestocked(ctx, restockAlertBatchSize)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, "restock alert sweep failed", "error", err)
		}
		delay := w.interval
		if notified == restockAlertBatchSize {
			delay = 0
		}
		timer.Reset(delay)
	}
}
