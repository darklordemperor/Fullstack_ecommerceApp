package usecase

import (
	"context"
	"fmt"
	"slices"
	"strconv"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// reviewReminderOrders finds the orders to remind about.
type reviewReminderOrders interface {
	// Due returns waiting orders delivered before the given time, oldest first.
	Due(ctx context.Context, deliveredBefore time.Time, limit int) ([]model.Order, error)
	// Reviewed returns which of the products the customer reviewed.
	Reviewed(ctx context.Context, customerID model.ID, productIDs []model.ID) ([]model.ID, error)
	// MarkDecided takes an order off the waiting list.
	MarkDecided(ctx context.Context, orderID model.ID) error
}

type reviewReminderProducts interface {
	FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error)
}

type reviewReminderPreferences interface {
	Get(ctx context.Context, userID model.ID) (model.NotificationPreferences, error)
}

// ReviewReminderUsecase asks customers once per order, some days after its
// delivery, to review the products they have not reviewed yet.
type ReviewReminderUsecase struct {
	orders        reviewReminderOrders
	products      reviewReminderProducts
	preferences   reviewReminderPreferences
	notifications domain.NotificationRepository
	delay         time.Duration
	work          WorkObserver
	now           func() time.Time
}

func NewReviewReminderUsecase(
	orders reviewReminderOrders, products reviewReminderProducts, preferences reviewReminderPreferences,
	notifications domain.NotificationRepository, delay time.Duration, work WorkObserver,
) *ReviewReminderUsecase {
	return &ReviewReminderUsecase{
		orders: orders, products: products, preferences: preferences, notifications: notifications,
		delay: delay, work: work, now: func() time.Time { return time.Now().UTC() },
	}
}

const reviewReminderBatchSize = 100

// Run looks for due orders on an interval.
func (u *ReviewReminderUsecase) Run(interval time.Duration) func(context.Context) {
	return func(ctx context.Context) {
		sweep(ctx, "review reminder", interval, reviewReminderBatchSize, u.Remind)
	}
}

// Remind decides up to limit due orders and returns how many. The
// notification is written before the order is marked, with a dedupe key per
// order, so a crash in between neither loses nor repeats it.
func (u *ReviewReminderUsecase) Remind(ctx context.Context, limit int) (int, error) {
	due, err := u.orders.Due(ctx, u.now().Add(-u.delay), limit)
	if err != nil {
		return 0, err
	}
	u.work.Polled(WorkerReviewReminder)
	for i := range due {
		itemCtx, done := u.work.Started(ctx, WorkerReviewReminder)
		err := u.remind(itemCtx, &due[i])
		if err == nil {
			err = u.orders.MarkDecided(itemCtx, due[i].ID)
		}
		done(err)
		if err != nil {
			return i, err
		}
	}
	return len(due), nil
}

func (u *ReviewReminderUsecase) remind(ctx context.Context, order *model.Order) error {
	// Whoever got money back, also in part, is not asked how they liked it.
	if order.Status != model.OrderStatusDelivered || order.RefundedSatang > 0 {
		return nil
	}
	preferences, err := u.preferences.Get(ctx, order.CustomerID)
	if err != nil || !preferences.ReviewReminders {
		return err
	}
	products, err := u.unreviewed(ctx, order)
	if err != nil || len(products) == 0 {
		return err
	}
	first, more := products[0], len(products)-1
	body := fmt.Sprintf("How do you like %s? Your review helps other shoppers.", first.Name)
	if more > 0 {
		body = fmt.Sprintf("How do you like %s and %d more? Your review helps other shoppers.", first.Name, more)
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: order.CustomerID,
		Type:   model.NotificationTypeReviewReminder,
		Title:  "Rate your purchase",
		Body:   body,
		Data: map[string]string{
			"order_id": order.ID.Hex(), "product_id": first.ID.Hex(),
			"product_name": first.Name, "more": strconv.Itoa(more),
		},
		DedupeKey: "review_reminder:" + order.ID.Hex(),
	}})
}

// unreviewed returns the order's products that are still sold and not
// reviewed by its customer, in the order's order.
func (u *ReviewReminderUsecase) unreviewed(ctx context.Context, order *model.Order) ([]model.Product, error) {
	ids := make([]model.ID, 0, len(order.Items))
	for _, item := range order.Items {
		if !slices.Contains(ids, item.ProductID) {
			ids = append(ids, item.ProductID)
		}
	}
	reviewed, err := u.orders.Reviewed(ctx, order.CustomerID, ids)
	if err != nil {
		return nil, err
	}
	ids = slices.DeleteFunc(ids, func(id model.ID) bool { return slices.Contains(reviewed, id) })
	if len(ids) == 0 {
		return nil, nil
	}
	products, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return nil, err
	}
	slices.SortFunc(products, func(a, b model.Product) int {
		return slices.Index(ids, a.ID) - slices.Index(ids, b.ID)
	})
	return products, nil
}
