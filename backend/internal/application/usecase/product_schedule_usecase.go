package usecase

import (
	"context"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ProductScheduleUsecase puts scheduled products on sale at their time and
// tells the shop's followers then.
type ProductScheduleUsecase struct {
	products domain.ScheduledProductRepository
	outbox   domain.NotificationOutboxRepository
	tx       domain.TransactionManager
	work     WorkObserver
	now      func() time.Time
}

func NewProductScheduleUsecase(
	products domain.ScheduledProductRepository, outbox domain.NotificationOutboxRepository,
	tx domain.TransactionManager, work WorkObserver,
) *ProductScheduleUsecase {
	return &ProductScheduleUsecase{
		products: products, outbox: outbox, tx: tx, work: work,
		now: func() time.Time { return time.Now().UTC() },
	}
}

const productScheduleBatchSize = 100

// Run looks for due products on an interval.
func (u *ProductScheduleUsecase) Run(interval time.Duration) func(context.Context) {
	return func(ctx context.Context) {
		sweep(ctx, "product schedule", interval, productScheduleBatchSize, u.PublishDue)
	}
}

// PublishDue publishes up to limit due products and returns how many. The
// product and the news about it are written together.
func (u *ProductScheduleUsecase) PublishDue(ctx context.Context, limit int) (int, error) {
	u.work.Polled(WorkerProductSchedule)
	for published := range limit {
		found := false
		err := u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
			product, err := u.products.PublishDue(ctx, u.now())
			if err != nil {
				return err
			}
			if found = product != nil; !found {
				return nil
			}
			return u.outbox.Enqueue(ctx, productPublishedEvent(product, product.Name))
		})
		if err != nil {
			return published, fmt.Errorf("publish scheduled product: %w", err)
		}
		if !found {
			return published, nil
		}
	}
	return limit, nil
}

func checkPublishTime(at *time.Time, now time.Time) error {
	if at != nil && (!at.After(now) || at.After(now.AddDate(0, 0, model.ProductScheduleDays))) {
		return domain.ErrInvalidPublishTime
	}
	return nil
}
