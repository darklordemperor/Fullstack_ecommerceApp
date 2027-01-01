package usecase

import (
	"context"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type CartUsecase struct {
	carts          domain.CartRepository
	products       domain.ProductRepository
	users          domain.UserRepository
	orders         domain.OrderRepository
	checkouts      domain.CheckoutRequestRepository
	reservations   domain.StockReservationRepository
	movements      domain.InventoryMovementRepository
	reservationTTL time.Duration
	tx             domain.TransactionManager
	coupons        *CouponUsecase
	shippingRates  domain.ShippingRateReader
	flashSales     flashSaleClaimer
	bundles        bundleSource
	points         *PointsUsecase
	turns          *productTurns
}

type flashSaleClaimer interface {
	Claim(ctx context.Context, claim model.FlashSaleClaim, perCustomerLimit int, now time.Time) (bool, error)
}

// WithPoints lets customers pay part of a checkout with loyalty points.
func (u *CartUsecase) WithPoints(points *PointsUsecase) *CartUsecase {
	u.points = points
	return u
}

// WithBundles takes the shops' bundle discounts off at checkout.
func (u *CartUsecase) WithBundles(bundles bundleSource) *CartUsecase {
	u.bundles = bundles
	return u
}

// WithFlashSales claims flash sale units for sale-priced lines at checkout.
// Products must then be read through FlashSaleProducts so lines carry the
// sale.
func (u *CartUsecase) WithFlashSales(sales flashSaleClaimer) *CartUsecase {
	u.flashSales = sales
	return u
}

// WithShippingRates charges each order its shop's delivery fee. Without it
// orders ship free, as before shops could set a fee.
func (u *CartUsecase) WithShippingRates(rates domain.ShippingRateReader) *CartUsecase {
	u.shippingRates = rates
	return u
}

func (u *CartUsecase) WithInventoryMovements(
	movements domain.InventoryMovementRepository,
) *CartUsecase {
	u.movements = movements
	return u
}

func NewCartUsecase(
	carts domain.CartRepository,
	products domain.ProductRepository,
	users domain.UserRepository,
	orders domain.OrderRepository,
	checkouts domain.CheckoutRequestRepository,
	reservations domain.StockReservationRepository,
	reservationTTL time.Duration,
	tx domain.TransactionManager,
	coupons *CouponUsecase,
) *CartUsecase {
	return &CartUsecase{
		carts: carts, products: products, users: users, orders: orders,
		checkouts: checkouts, reservations: reservations,
		reservationTTL: reservationTTL, tx: tx, coupons: coupons,
		turns: newProductTurns(),
	}
}

// Get returns the cart with today's prices and stock. Reading never stores
// anything, so it cannot undo a change made at the same time.
func (u *CartUsecase) Get(ctx context.Context, userID model.ID) (*model.Cart, error) {
	cart, products, err := u.loadCart(ctx, userID)
	if err != nil {
		return nil, err
	}
	return cart, products.refresh(cart)
}

func (u *CartUsecase) Add(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
	quantity int,
) (*model.Cart, error) {
	return u.changeCart(ctx, userID, []model.ID{productID}, func(cart *model.Cart, products cartProducts) (bool, error) {
		product := products[productID]
		if product == nil {
			return false, domain.ErrNotFound
		}
		if i := cartLine(cart, productID, variantID); i >= 0 {
			cart.Items[i].Quantity += quantity
			return true, ensureRequestedStock(product, variantID, cart.Items[i].Quantity)
		}
		item, err := cartItemFromProduct(product, variantID, quantity)
		cart.Items = append(cart.Items, item)
		return true, err
	})
}

func (u *CartUsecase) Update(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
	quantity int,
) (*model.Cart, error) {
	return u.changeCart(ctx, userID, nil, func(cart *model.Cart, products cartProducts) (bool, error) {
		i := cartLine(cart, productID, variantID)
		if i < 0 {
			return false, domain.ErrCartItemNotFound
		}
		product := products[productID]
		if product == nil {
			return false, domain.ErrProductUnavailable
		}
		cart.Items[i].Quantity = quantity
		return true, ensureRequestedStock(product, variantID, quantity)
	})
}

func (u *CartUsecase) Remove(
	ctx context.Context,
	userID, productID model.ID,
	variantID string,
) (*model.Cart, error) {
	return u.changeCart(ctx, userID, nil, func(cart *model.Cart, _ cartProducts) (bool, error) {
		i := cartLine(cart, productID, variantID)
		if i < 0 {
			return false, nil
		}
		cart.Items = slices.Delete(cart.Items, i, i+1)
		return true, nil
	})
}

func (u *CartUsecase) Clear(ctx context.Context, userID model.ID) (*model.Cart, error) {
	return u.changeCart(ctx, userID, nil, func(cart *model.Cart, _ cartProducts) (bool, error) {
		changed := len(cart.Items) > 0
		cart.Items = []model.CartItem{}
		return changed, nil
	})
}
