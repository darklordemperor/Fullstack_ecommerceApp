package usecase

import (
	"context"
	"fmt"
	"log/slog"
	"strconv"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// StockAlertUsecase tells sellers when a product runs low. Stock falls in many
// places (checkouts, edits, files), so a sweep finds it instead of each write.
type StockAlertUsecase struct {
	alerts        domain.StockAlertRepository
	products      restockProducts
	notifications domain.NotificationRepository
	now           func() time.Time
	work          WorkObserver
}

func NewStockAlertUsecase(
	alerts domain.StockAlertRepository,
	products restockProducts,
	notifications domain.NotificationRepository,
) *StockAlertUsecase {
	return &StockAlertUsecase{
		alerts: alerts, products: products, notifications: notifications,
		now:  func() time.Time { return time.Now().UTC() },
		work: unobserved{},
	}
}

// WithWorkObserver reports each handled change to metrics and traces.
func (u *StockAlertUsecase) WithWorkObserver(observer WorkObserver) *StockAlertUsecase {
	u.work = observer
	return u
}

// List returns the seller's limits; a product left out has none.
func (u *StockAlertUsecase) List(ctx context.Context, sellerID model.ID) ([]model.StockAlert, error) {
	return u.alerts.ListBySeller(ctx, sellerID)
}

// Set watches one of the seller's products. A product already at the limit is
// reported by the next sweep.
func (u *StockAlertUsecase) Set(
	ctx context.Context,
	sellerID, productID model.ID,
	threshold int,
) (*model.StockAlert, error) {
	if threshold < 1 || threshold > model.MaxStockAlertThreshold {
		return nil, domain.ErrInvalidStockAlert
	}
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	if product == nil || product.SellerID != sellerID {
		return nil, domain.ErrNotFound
	}
	alert := &model.StockAlert{
		SellerID: sellerID, ProductID: productID, Threshold: threshold, UpdatedAt: u.now(),
	}
	if err := u.alerts.Set(ctx, alert); err != nil {
		return nil, err
	}
	return alert, nil
}

// Remove stops watching a product; one that is not watched is fine.
func (u *StockAlertUsecase) Remove(ctx context.Context, sellerID, productID model.ID) error {
	return u.alerts.Remove(ctx, sellerID, productID)
}

// NotifyLowStock handles up to limit alerts whose low lines changed and
// returns how many. A line that is low is reported once, and again only after
// it was above the limit in between. The notification is written before the
// change is marked, with a dedupe key per revision, so a crash in between
// neither loses nor repeats it.
func (u *StockAlertUsecase) NotifyLowStock(ctx context.Context, limit int) (int, error) {
	changes, err := u.alerts.Changes(ctx, limit)
	if err != nil {
		return 0, err
	}
	u.work.Polled(WorkerLowStock)
	for i, change := range changes {
		itemCtx, done := u.work.Started(ctx, WorkerLowStock)
		err := u.report(itemCtx, change)
		done(err)
		if err != nil {
			return i, err
		}
	}
	return len(changes), nil
}

func (u *StockAlertUsecase) report(ctx context.Context, change model.LowStockChange) error {
	if len(change.Fresh) > 0 {
		left := lowStockLeft(change.Fresh)
		if err := u.notifications.CreateMany(ctx, []model.AppNotification{{
			UserID: change.SellerID,
			Type:   model.NotificationTypeLowStock,
			Title:  "Low stock",
			Body:   fmt.Sprintf("%s: %s left.", change.ProductName, left),
			// The app words it in its own language from the name and what is left.
			Data: map[string]string{
				"product_id": change.ProductID.Hex(), "product_name": change.ProductName, "left": left,
			},
			DedupeKey: "low_stock:" + change.AlertID.Hex() + ":" +
				strconv.FormatInt(change.Revision, 10),
		}}); err != nil {
			return err
		}
	}
	return u.alerts.MarkHandled(ctx, change)
}

// lowStockNamed is how many variants one notification names.
const lowStockNamed = 3

// lowStockLeft words what is left: "3", or "M 2, L 1, +2" for variants.
func lowStockLeft(lines []model.LowStockLine) string {
	if len(lines) == 1 && lines[0].VariantID == "" {
		return strconv.Itoa(lines[0].Stock)
	}
	named := make([]string, 0, lowStockNamed+1)
	for _, line := range lines[:min(len(lines), lowStockNamed)] {
		named = append(named, line.Name+" "+strconv.Itoa(line.Stock))
	}
	if more := len(lines) - lowStockNamed; more > 0 {
		named = append(named, "+"+strconv.Itoa(more))
	}
	return strings.Join(named, ", ")
}

// stockAlertBatchSize bounds one sweep; a full batch sweeps again at once.
const stockAlertBatchSize = 100

// StockAlertWorker runs NotifyLowStock on an interval.
type StockAlertWorker struct {
	alerts   *StockAlertUsecase
	interval time.Duration
}

func NewStockAlertWorker(alerts *StockAlertUsecase, interval time.Duration) *StockAlertWorker {
	if interval <= 0 {
		interval = 30 * time.Second
	}
	return &StockAlertWorker{alerts: alerts, interval: interval}
}

func (w *StockAlertWorker) Run(ctx context.Context) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		handled, err := w.alerts.NotifyLowStock(ctx, stockAlertBatchSize)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, "low stock sweep failed", "error", err)
		}
		delay := w.interval
		if handled == stockAlertBatchSize {
			delay = 0
		}
		timer.Reset(delay)
	}
}
