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

// cartReminderCarts finds the carts to remind about.
type cartReminderCarts interface {
	// Due returns waiting carts nobody changed since the given time, oldest first.
	Due(ctx context.Context, leftBefore time.Time, limit int) ([]model.Cart, error)
	// MarkDecided takes a cart off the waiting list unless it was changed since.
	MarkDecided(ctx context.Context, cart *model.Cart) error
}

type cartReminderProducts interface {
	FindByIDs(ctx context.Context, ids []model.ID) ([]model.Product, error)
}

type cartReminderPreferences interface {
	Get(ctx context.Context, userID model.ID) (model.NotificationPreferences, error)
}

// CartReminderUsecase reminds customers once of a cart they left, about what
// can still be bought. Changing the cart starts the wait again.
type CartReminderUsecase struct {
	carts         cartReminderCarts
	products      cartReminderProducts
	shops         domain.ShippingRateReader
	preferences   cartReminderPreferences
	notifications domain.NotificationRepository
	delay         time.Duration
	work          WorkObserver
	now           func() time.Time
}

func NewCartReminderUsecase(
	carts cartReminderCarts, products cartReminderProducts, shops domain.ShippingRateReader,
	preferences cartReminderPreferences, notifications domain.NotificationRepository,
	delay time.Duration, work WorkObserver,
) *CartReminderUsecase {
	return &CartReminderUsecase{
		carts: carts, products: products, shops: shops, preferences: preferences, notifications: notifications,
		delay: delay, work: work, now: func() time.Time { return time.Now().UTC() },
	}
}

const cartReminderBatchSize = 100

// Run looks for due carts on an interval.
func (u *CartReminderUsecase) Run(interval time.Duration) func(context.Context) {
	return func(ctx context.Context) {
		sweep(ctx, "cart reminder", interval, cartReminderBatchSize, u.Remind)
	}
}

// Remind decides up to limit due carts and returns how many. The notification
// is written before the cart is marked, with a dedupe key per state of the
// cart, so a crash in between neither loses nor repeats it.
func (u *CartReminderUsecase) Remind(ctx context.Context, limit int) (int, error) {
	due, err := u.carts.Due(ctx, u.now().Add(-u.delay), limit)
	if err != nil {
		return 0, err
	}
	u.work.Polled(WorkerCartReminder)
	for i := range due {
		itemCtx, done := u.work.Started(ctx, WorkerCartReminder)
		err := u.remind(itemCtx, &due[i])
		if err == nil {
			err = u.carts.MarkDecided(itemCtx, &due[i])
		}
		done(err)
		if err != nil {
			return i, err
		}
	}
	return len(due), nil
}

func (u *CartReminderUsecase) remind(ctx context.Context, cart *model.Cart) error {
	preferences, err := u.preferences.Get(ctx, cart.UserID)
	if err != nil || !preferences.CartReminders {
		return err
	}
	products, err := u.buyable(ctx, cart)
	if err != nil || len(products) == 0 {
		return err
	}
	first, more := products[0], len(products)-1
	body := fmt.Sprintf("%s is still in your cart.", first.Name)
	if more > 0 {
		body = fmt.Sprintf("%s and %d more are still in your cart.", first.Name, more)
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: cart.UserID,
		Type:   model.NotificationTypeCartReminder,
		Title:  "Still thinking it over?",
		Body:   body,
		Data: map[string]string{
			"product_id": first.ID.Hex(), "product_name": first.Name, "more": strconv.Itoa(more),
		},
		DedupeKey: fmt.Sprintf("cart_reminder:%s:%d", cart.ID.Hex(), cart.Version),
	}})
}

// buyable returns the cart's products that could be ordered now, in the
// cart's order: on sale, in stock, and from a shop that is not on holiday.
func (u *CartReminderUsecase) buyable(ctx context.Context, cart *model.Cart) ([]model.Product, error) {
	ids := make([]model.ID, 0, len(cart.Items))
	for _, item := range cart.Items {
		if !slices.Contains(ids, item.ProductID) {
			ids = append(ids, item.ProductID)
		}
	}
	if len(ids) == 0 {
		return nil, nil
	}
	products, err := u.products.FindByIDs(ctx, ids)
	if err != nil {
		return nil, err
	}
	products = slices.DeleteFunc(products, func(product model.Product) bool {
		return !slices.ContainsFunc(cart.Items, func(item model.CartItem) bool {
			return item.ProductID == product.ID && lineInStock(product, item.VariantID)
		})
	})
	shops := make([]model.ID, len(products))
	for i, product := range products {
		shops[i] = product.SellerID
	}
	rates, err := u.shops.ShippingRates(ctx, shops)
	if err != nil {
		return nil, err
	}
	products = slices.DeleteFunc(products, func(product model.Product) bool {
		return rates[product.SellerID].HolidayUntil != ""
	})
	slices.SortFunc(products, func(a, b model.Product) int {
		return slices.Index(ids, a.ID) - slices.Index(ids, b.ID)
	})
	return products, nil
}

func lineInStock(product model.Product, variantID string) bool {
	if len(product.Variants) == 0 {
		return variantID == "" && product.Stock > 0
	}
	return slices.ContainsFunc(product.Variants, func(variant model.ProductVariant) bool {
		return variant.ID == variantID && variant.Active && variant.Stock > 0
	})
}
