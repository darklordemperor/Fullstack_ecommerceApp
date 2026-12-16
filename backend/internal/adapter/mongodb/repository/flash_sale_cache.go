package repository

import (
	"context"
	"sync"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"go.mongodb.org/mongo-driver/v2/bson"
	"go.mongodb.org/mongo-driver/v2/mongo"
)

var _ domain.FlashSaleRepository = (*CachedFlashSales)(nil)

// CachedFlashSales serves ActiveForProducts, which runs on every shopper
// read of a product (catalog page, product, cart, coupon quote; 27,000 times
// in one load-test run), from a short-lived snapshot of the sales that run
// within the next ttl instead of a query per read. The sale set is small
// (running sales only), so the snapshot holds all of them and each call
// filters by product and by the time it is asked for.
//
// Reads inside a MongoDB transaction (checkout pricing) skip the snapshot and
// query the database, so what a customer is charged never comes from it; the
// claim in that transaction is conditional on the stored units anyway. Writes
// through this instance (create, cancel, claim, redeem, release) drop the
// snapshot; another instance's writes show here within ttl. A zero ttl turns
// the cache off.
type CachedFlashSales struct {
	*FlashSaleRepository
	ttl time.Duration
	now func() time.Time

	mu         sync.Mutex
	snapshot   []model.FlashSale
	validUntil time.Time
	// loads counts snapshot reads from MongoDB (tests).
	loads int
}

func NewCachedFlashSales(repository *FlashSaleRepository, ttl time.Duration) *CachedFlashSales {
	return &CachedFlashSales{FlashSaleRepository: repository, ttl: ttl, now: time.Now}
}

func (c *CachedFlashSales) ActiveForProducts(
	ctx context.Context,
	productIDs []model.ID,
	now time.Time,
) (map[model.ID]model.FlashSale, error) {
	if c.ttl <= 0 || mongo.SessionFromContext(ctx) != nil || len(productIDs) == 0 {
		return c.FlashSaleRepository.ActiveForProducts(ctx, productIDs, now)
	}
	sales, err := c.running(ctx)
	if err != nil {
		return nil, err
	}
	wanted := make(map[model.ID]bool, len(productIDs))
	for _, id := range productIDs {
		wanted[id] = true
	}
	active := map[model.ID]model.FlashSale{}
	for _, sale := range sales {
		if wanted[sale.ProductID] && !sale.StartsAt.After(now) && sale.EndsAt.After(now) {
			active[sale.ProductID] = sale
		}
	}
	return active, nil
}

// running returns the snapshot, reloading it once it is ttl old. The
// snapshot covers sales that start before it expires, so one starting
// meanwhile is already in it and appears at its start time.
func (c *CachedFlashSales) running(ctx context.Context) ([]model.FlashSale, error) {
	c.mu.Lock()
	defer c.mu.Unlock()
	now := c.now()
	if c.snapshot != nil && now.Before(c.validUntil) {
		return c.snapshot, nil
	}
	until := now.Add(c.ttl)
	cursor, err := c.sales.Find(ctx, bson.M{
		"cancelled_at":    nil,
		"starts_at":       bson.M{"$lte": until},
		"ends_at":         bson.M{"$gt": now},
		"remaining_units": bson.M{"$gt": 0},
	})
	if err != nil {
		return nil, err
	}
	sales := []model.FlashSale{}
	if err := cursor.All(ctx, &sales); err != nil {
		return nil, err
	}
	c.snapshot, c.validUntil = sales, until
	c.loads++
	return sales, nil
}

func (c *CachedFlashSales) invalidate() {
	c.mu.Lock()
	c.snapshot = nil
	c.mu.Unlock()
}

func (c *CachedFlashSales) Create(ctx context.Context, sale *model.FlashSale) error {
	defer c.invalidate()
	return c.FlashSaleRepository.Create(ctx, sale)
}

func (c *CachedFlashSales) Cancel(ctx context.Context, id, sellerID model.ID, now time.Time) (bool, error) {
	defer c.invalidate()
	return c.FlashSaleRepository.Cancel(ctx, id, sellerID, now)
}

func (c *CachedFlashSales) Claim(
	ctx context.Context,
	claim model.FlashSaleClaim,
	perCustomerLimit int,
	now time.Time,
) (bool, error) {
	defer c.invalidate()
	return c.FlashSaleRepository.Claim(ctx, claim, perCustomerLimit, now)
}

func (c *CachedFlashSales) RedeemCheckout(ctx context.Context, checkoutID model.ID) error {
	defer c.invalidate()
	return c.FlashSaleRepository.RedeemCheckout(ctx, checkoutID)
}

func (c *CachedFlashSales) ReleaseCheckout(ctx context.Context, checkoutID model.ID) error {
	defer c.invalidate()
	return c.FlashSaleRepository.ReleaseCheckout(ctx, checkoutID)
}
