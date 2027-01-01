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

// shipAlertOrders finds orders that should be on their way.
type shipAlertOrders interface {
	Due(ctx context.Context, alert, day string, placedBefore time.Time, limit int) ([]model.Order, error)
	CountDue(ctx context.Context, sellerID model.ID, day string) (int64, error)
	SetNext(ctx context.Context, orderIDs []model.ID, next string) error
}

// ShipAlertUsecase reminds shops of the orders they should ship today, and
// tells the customers of those that were not shipped in time.
type ShipAlertUsecase struct {
	orders        shipAlertOrders
	notifications domain.NotificationRepository
	work          WorkObserver
	now           func() time.Time
}

func NewShipAlertUsecase(
	orders shipAlertOrders, notifications domain.NotificationRepository, work WorkObserver,
) *ShipAlertUsecase {
	return &ShipAlertUsecase{
		orders: orders, notifications: notifications, work: work, now: func() time.Time { return time.Now().UTC() },
	}
}

const shipAlertBatchSize = 200

// RunShops and RunCustomers look for due orders on an interval.
func (u *ShipAlertUsecase) RunShops(interval time.Duration) func(context.Context) {
	return func(ctx context.Context) {
		sweep(ctx, "ship alert for shops", interval, shipAlertBatchSize, u.AlertShops)
	}
}

func (u *ShipAlertUsecase) RunCustomers(interval time.Duration) func(context.Context) {
	return func(ctx context.Context) {
		sweep(ctx, "ship alert for customers", interval, shipAlertBatchSize, u.AlertCustomers)
	}
}

// AlertShops tells each shop once a day how many orders it should ship until
// the end of today, and returns how many orders it looked at. An order placed
// today is left for tomorrow: its shop has just heard of it.
func (u *ShipAlertUsecase) AlertShops(ctx context.Context, limit int) (int, error) {
	now := u.now()
	today := model.BangkokDayStart(now)
	if now.Before(today.Add(model.ShipAlertHour * time.Hour)) {
		return 0, nil
	}
	day := model.BangkokDay(now)
	return u.each(ctx, model.ShipAlertShop, day, today, limit,
		func(ctx context.Context, orders []model.Order) error {
			shops := []model.ID{}
			for _, order := range orders {
				if order.AwaitsShipping() && !slices.Contains(shops, order.SellerID) {
					shops = append(shops, order.SellerID)
				}
			}
			for _, shop := range shops {
				count, err := u.orders.CountDue(ctx, shop, day)
				if err != nil {
					return err
				}
				if count == 0 {
					continue
				}
				if err := u.notifications.CreateMany(ctx, []model.AppNotification{{
					UserID: shop, Type: model.NotificationTypeShipDue,
					Title:     "Orders to ship today",
					Body:      "Orders that should be shipped by today: " + strconv.FormatInt(count, 10) + ".",
					Data:      map[string]string{"orders": strconv.FormatInt(count, 10)},
					DedupeKey: fmt.Sprintf("ship_due:%s:%s", shop.Hex(), day),
				}}); err != nil {
					return err
				}
			}
			return nil
		})
}

// AlertCustomers tells the customers of orders that should have been shipped
// before today, once per order, and returns how many orders it looked at.
func (u *ShipAlertUsecase) AlertCustomers(ctx context.Context, limit int) (int, error) {
	now := u.now()
	today := model.BangkokDayStart(now)
	if now.Before(today.Add(model.ShipAlertHour * time.Hour)) {
		return 0, nil
	}
	yesterday := model.BangkokDay(today.AddDate(0, 0, -1))
	return u.each(ctx, model.ShipAlertCustomer, yesterday, now.Add(-model.ShipLateAfter), limit,
		func(ctx context.Context, orders []model.Order) error {
			notices := []model.AppNotification{}
			for _, order := range orders {
				if !order.AwaitsShipping() {
					continue
				}
				number := orderNumber(order.ID)
				notices = append(notices, model.AppNotification{
					UserID: order.CustomerID, Type: model.NotificationTypeOrderLate,
					Title: "Your order is taking longer",
					Body:  order.SellerName + " has not shipped order #" + number + " yet. You can ask the shop in a chat.",
					Data: map[string]string{
						"order_id": order.ID.Hex(), "order_number": number, "shop": order.SellerName,
					},
					DedupeKey: "order_late:" + order.ID.Hex(),
				})
			}
			if len(notices) == 0 {
				return nil
			}
			return u.notifications.CreateMany(ctx, notices)
		})
}

// each tells the orders' people first and then moves the orders on. The
// notifications have dedupe keys, so a crash in between neither loses nor
// repeats one. Orders that were shipped or cancelled just move on.
func (u *ShipAlertUsecase) each(
	ctx context.Context, alert, day string, placedBefore time.Time, limit int,
	tell func(context.Context, []model.Order) error,
) (int, error) {
	due, err := u.orders.Due(ctx, alert, day, placedBefore, limit)
	if err != nil {
		return 0, err
	}
	u.work.Polled(WorkerShipAlert)
	if len(due) == 0 {
		return 0, nil
	}
	itemCtx, done := u.work.Started(ctx, WorkerShipAlert)
	err = tell(itemCtx, due)
	if err == nil {
		err = u.moveOn(itemCtx, alert, due)
	}
	done(err)
	if err != nil {
		return 0, fmt.Errorf("ship alerts: %w", err)
	}
	return len(due), nil
}

func (u *ShipAlertUsecase) moveOn(ctx context.Context, alert string, orders []model.Order) error {
	waiting, closed := []model.ID{}, []model.ID{}
	for _, order := range orders {
		if alert == model.ShipAlertShop && order.AwaitsShipping() {
			waiting = append(waiting, order.ID)
		} else {
			closed = append(closed, order.ID)
		}
	}
	if len(waiting) > 0 {
		if err := u.orders.SetNext(ctx, waiting, model.ShipAlertCustomer); err != nil {
			return err
		}
	}
	if len(closed) == 0 {
		return nil
	}
	return u.orders.SetNext(ctx, closed, "")
}
