package usecase

import (
	"context"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type pointsOrders interface {
	FindByID(ctx context.Context, orderID model.ID) (*model.Order, error)
}

// pointsReleaser gives the points of a checkout that was never paid back.
type pointsReleaser interface {
	ReleaseCheckout(ctx context.Context, checkoutID model.ID) error
}

// PointsUsecase keeps the customers' loyalty points. Checkout spends them in
// its own transaction; a worker gives them once an order can no longer be
// returned, and corrects them after a refund.
type PointsUsecase struct {
	points domain.PointsRepository
	orders pointsOrders
	tx     domain.TransactionManager
	work   WorkObserver
	now    func() time.Time
	// delay is how long after delivery an order earns its points.
	delay time.Duration
}

func NewPointsUsecase(
	points domain.PointsRepository, orders pointsOrders, tx domain.TransactionManager, work WorkObserver,
) *PointsUsecase {
	return &PointsUsecase{
		points: points, orders: orders, tx: tx, work: work, now: func() time.Time { return time.Now().UTC() },
		delay: model.ReturnWindow,
	}
}

// WithDelay gives the points sooner or later than after the days for returns.
func (u *PointsUsecase) WithDelay(delay time.Duration) *PointsUsecase {
	u.delay = delay
	return u
}

// Wallet is what the customer has and the latest movements.
func (u *PointsUsecase) Wallet(ctx context.Context, userID model.ID) (*model.PointsWallet, error) {
	lots, err := u.points.OpenLots(ctx, userID, u.now())
	if err != nil {
		return nil, fmt.Errorf("read points: %w", err)
	}
	wallet := &model.PointsWallet{}
	for _, lot := range lots {
		wallet.Balance += lot.Left
	}
	if len(lots) > 0 {
		wallet.ExpiringPoints, wallet.ExpiringAt = lots[0].Left, &lots[0].ExpiresAt
	}
	if wallet.Owed, err = u.points.Owed(ctx, userID); err != nil {
		return nil, fmt.Errorf("read owed points: %w", err)
	}
	if wallet.Entries, err = u.points.Entries(ctx, userID, model.PointsHistoryLimit); err != nil {
		return nil, fmt.Errorf("read points history: %w", err)
	}
	return wallet, nil
}

// Spend pays part of a checkout's orders with points, those that expire first
// first. It runs inside the checkout's transaction, after the vouchers and
// before delivery fees.
func (u *PointsUsecase) Spend(
	ctx context.Context, userID, checkoutID model.ID, points int, orders []model.Order,
) error {
	if points == 0 {
		return nil
	}
	if points < 0 || points > model.MaxPoints(ordersTotalSatang(orders)) {
		return domain.ErrPointsUnavailable
	}
	if _, err := u.points.Lock(ctx, userID); err != nil {
		return fmt.Errorf("lock points: %w", err)
	}
	parts, missing, err := u.take(ctx, userID, points)
	if err != nil {
		return err
	}
	if missing > 0 {
		return domain.ErrPointsUnavailable
	}
	now := u.now()
	if err := u.points.SaveSpend(ctx, model.PointSpend{
		CheckoutID: checkoutID, UserID: userID, Points: points, Parts: parts, CreatedAt: now,
	}); err != nil {
		return fmt.Errorf("save spent points: %w", err)
	}
	model.SplitPoints(orders, int64(points)*model.PointSatang)
	return u.log(ctx, userID, model.PointsSpent, -points, "")
}

// take empties lots, the first to expire first, and says how many points it
// could not find.
func (u *PointsUsecase) take(
	ctx context.Context, userID model.ID, points int,
) ([]model.PointSpendPart, int, error) {
	lots, err := u.points.OpenLots(ctx, userID, u.now())
	if err != nil {
		return nil, 0, fmt.Errorf("read points: %w", err)
	}
	parts := []model.PointSpendPart{}
	for i := range lots {
		if points == 0 {
			break
		}
		used := min(points, lots[i].Left)
		lots[i].Left -= used
		points -= used
		parts = append(parts, model.PointSpendPart{LotID: lots[i].ID, Points: used})
	}
	if err := u.points.SaveLots(ctx, lots[:len(parts)]...); err != nil {
		return nil, 0, fmt.Errorf("take points: %w", err)
	}
	return parts, points, nil
}

// ReleaseCheckout puts the points of a cancelled, expired or failed checkout
// back where they came from, with the expiry they had. It runs inside the
// transaction that releases the checkout's stock, and does nothing twice.
func (u *PointsUsecase) ReleaseCheckout(ctx context.Context, checkoutID model.ID) error {
	spend, err := u.points.FindSpend(ctx, checkoutID)
	if err != nil {
		return fmt.Errorf("find spent points: %w", err)
	}
	if spend == nil || spend.Released {
		return nil
	}
	owed, err := u.points.Lock(ctx, spend.UserID)
	if err != nil {
		return fmt.Errorf("lock points: %w", err)
	}
	ids, taken := make([]model.ID, len(spend.Parts)), map[model.ID]int{}
	for i, part := range spend.Parts {
		ids[i] = part.LotID
		taken[part.LotID] += part.Points
	}
	lots, err := u.points.FindLots(ctx, ids)
	if err != nil {
		return fmt.Errorf("find points: %w", err)
	}
	for i := range lots {
		paid := min(owed, taken[lots[i].ID])
		owed -= paid
		lots[i].Left += taken[lots[i].ID] - paid
	}
	if err := u.points.SaveLots(ctx, lots...); err != nil {
		return fmt.Errorf("release points: %w", err)
	}
	if err := u.points.SetOwed(ctx, spend.UserID, owed); err != nil {
		return fmt.Errorf("save owed points: %w", err)
	}
	spend.Released = true
	if err := u.points.SaveSpend(ctx, *spend); err != nil {
		return fmt.Errorf("save released points: %w", err)
	}
	return u.log(ctx, spend.UserID, model.PointsReleased, spend.Points, "")
}

const pointsBatchSize = 100

// Run works out the points of due orders on an interval.
func (u *PointsUsecase) Run(interval time.Duration) func(context.Context) {
	return func(ctx context.Context) {
		sweep(ctx, "loyalty points", interval, pointsBatchSize, u.SettleDue)
	}
}

// SettleDue works out up to limit due orders and returns how many.
func (u *PointsUsecase) SettleDue(ctx context.Context, limit int) (int, error) {
	due, err := u.points.DueOrders(ctx, u.now(), limit)
	if err != nil {
		return 0, err
	}
	u.work.Polled(WorkerLoyaltyPoints)
	for i, orderID := range due {
		itemCtx, done := u.work.Started(ctx, WorkerLoyaltyPoints)
		err := u.tx.WithinTransaction(itemCtx, func(txCtx context.Context) error {
			return u.settle(txCtx, orderID)
		})
		done(err)
		if err != nil {
			return i, fmt.Errorf("settle points of order %s: %w", orderID.Hex(), err)
		}
	}
	return len(due), nil
}

// settle brings the order's two lots to what the order is worth now, so it
// can run again after every refund and never gives anything twice.
func (u *PointsUsecase) settle(ctx context.Context, orderID model.ID) error {
	order, err := u.orders.FindByID(ctx, orderID)
	now := u.now()
	if err != nil || order == nil || order.PointsDueAt == nil || order.PointsDueAt.After(now) {
		return err // Another instance was faster.
	}
	earned, returned := model.PointsForOrder(*order)
	owed, err := u.points.Lock(ctx, order.CustomerID)
	if err != nil {
		return fmt.Errorf("lock points: %w", err)
	}
	if owed, err = u.adjust(ctx, order, model.PointsReturned, returned, owed); err != nil {
		return err
	}
	next, err := u.earnLater(ctx, order, now)
	if err != nil {
		return err
	}
	if next == nil {
		if owed, err = u.adjust(ctx, order, model.PointsEarned, earned, owed); err != nil {
			return err
		}
	}
	if err := u.points.SetOwed(ctx, order.CustomerID, owed); err != nil {
		return fmt.Errorf("save owed points: %w", err)
	}
	return u.points.SetOrderDue(ctx, orderID, next)
}

// earnLater says when to look again at an order that may still be returned;
// nil when its points can be worked out now.
func (u *PointsUsecase) earnLater(ctx context.Context, order *model.Order, now time.Time) (*time.Time, error) {
	if order.PaymentStatus != model.PaymentStatusPaid || order.DeliveredAt == nil {
		return nil, nil
	}
	if end := order.DeliveredAt.UTC().Add(u.delay); end.After(now) {
		return &end, nil
	}
	open, err := u.points.HasOpenClaim(ctx, order.ID)
	if err != nil {
		return nil, fmt.Errorf("find open claims: %w", err)
	}
	if !open {
		return nil, nil
	}
	tomorrow := now.Add(24 * time.Hour)
	return &tomorrow, nil
}

// adjust changes what the customer got for the order to target and returns
// what the customer owes afterwards.
func (u *PointsUsecase) adjust(
	ctx context.Context, order *model.Order, kind string, target, owed int,
) (int, error) {
	lot, err := u.points.FindOrderLot(ctx, order.ID, kind)
	if err != nil {
		return owed, fmt.Errorf("find the order's points: %w", err)
	}
	now := u.now()
	if lot == nil {
		lot = &model.PointLot{
			ID: model.NewID(), UserID: order.CustomerID, OrderID: order.ID, Kind: kind,
			CreatedAt: now, ExpiresAt: now.AddDate(model.PointsLifetimeYears, 0, 0),
		}
	}
	change := target - lot.Points
	if change == 0 {
		return owed, nil
	}
	lot.Points = target
	if change > 0 {
		paid := min(owed, change)
		lot.Left += change - paid
		if err := u.points.SaveLots(ctx, *lot); err != nil {
			return owed, fmt.Errorf("give points: %w", err)
		}
		return owed - paid, u.log(ctx, order.CustomerID, kind, change, order.ID)
	}
	// Points that expired unused are gone already.
	back := -change
	if !lot.ExpiresAt.After(now) {
		back = max(0, back-lot.Left)
		lot.Left = 0
	}
	own := min(lot.Left, back)
	lot.Left -= own
	if err := u.points.SaveLots(ctx, *lot); err != nil {
		return owed, fmt.Errorf("take points back: %w", err)
	}
	_, missing, err := u.take(ctx, order.CustomerID, back-own)
	if err != nil || back == 0 {
		return owed, err
	}
	return owed + missing, u.log(ctx, order.CustomerID, model.PointsTakenBack, -back, order.ID)
}

func (u *PointsUsecase) log(ctx context.Context, userID model.ID, kind string, points int, orderID model.ID) error {
	if err := u.points.AddEntry(ctx, model.PointEntry{
		ID: model.NewID(), UserID: userID, Kind: kind, Points: points, OrderID: orderID, CreatedAt: u.now(),
	}); err != nil {
		return fmt.Errorf("write points history: %w", err)
	}
	return nil
}
