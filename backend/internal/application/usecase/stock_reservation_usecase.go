package usecase

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

const reservationExpiryBatchSize = 100

// StockReservationUsecase owns the reservation state machine. Callers that
// invoke Commit or Release must already be inside the same MongoDB transaction
// as the related checkout/order mutation.
type StockReservationUsecase struct {
	reservations domain.StockReservationRepository
	movements    domain.InventoryMovementRepository
	products     domain.ProductRepository
	checkouts    domain.CheckoutRequestRepository
	orders       domain.OrderRepository
	coupons      domain.CouponRepository
	flashSales   flashSaleSettler
	points       pointsReleaser
	tx           domain.TransactionManager
	payments     domain.PaymentIntentCanceller
	// Settles a payment the provider completed but never told us about.
	recoverPayment func(ctx context.Context, reference string) (bool, error)
	retention      time.Duration
	work           WorkObserver
}

// WithWorkObserver reports each expiry to metrics and traces.
func (u *StockReservationUsecase) WithWorkObserver(observer WorkObserver) *StockReservationUsecase {
	u.work = observer
	return u
}

// WithPaymentCancellation makes expiry cancel the checkout's provider payment
// before releasing stock, so a customer cannot be charged for an order that
// expired while the payment sheet was still open.
func (u *StockReservationUsecase) WithPaymentCancellation(
	payments domain.PaymentIntentCanceller,
) *StockReservationUsecase {
	u.payments = payments
	return u
}

// WithPoints gives the points spent on a cancelled or expired checkout back.
func (u *StockReservationUsecase) WithPoints(points pointsReleaser) *StockReservationUsecase {
	u.points = points
	return u
}

// WithFlashSales returns a cancelled or expired checkout's flash sale
// units to the sale, alongside its stock and coupons.
func (u *StockReservationUsecase) WithFlashSales(sales flashSaleSettler) *StockReservationUsecase {
	u.flashSales = sales
	return u
}

func (u *StockReservationUsecase) WithInventoryMovements(
	movements domain.InventoryMovementRepository,
) *StockReservationUsecase {
	u.movements = movements
	return u
}

func NewStockReservationUsecase(
	reservations domain.StockReservationRepository,
	products domain.ProductRepository,
	checkouts domain.CheckoutRequestRepository,
	orders domain.OrderRepository,
	coupons domain.CouponRepository,
	tx domain.TransactionManager,
	retention time.Duration,
) *StockReservationUsecase {
	if retention <= 0 {
		retention = 30 * 24 * time.Hour
	}
	return &StockReservationUsecase{
		reservations: reservations,
		products:     products,
		checkouts:    checkouts,
		orders:       orders,
		coupons:      coupons,
		tx:           tx,
		retention:    retention,
		work:         unobserved{},
	}
}

func (u *StockReservationUsecase) Commit(
	ctx context.Context,
	checkoutID model.ID,
) error {
	reservations, err := u.reservations.FindByCheckout(ctx, checkoutID)
	if err != nil {
		return fmt.Errorf("find checkout reservations: %w", err)
	}
	if len(reservations) == 0 {
		// Checkouts created before migration v12 already decremented stock but
		// have no reservation documents. Keep them payable during deployment.
		return nil
	}
	reserved, committed, released := reservationStatusCounts(reservations)
	if released > 0 {
		return domain.ErrStockReservationExpired
	}
	if committed == len(reservations) {
		return nil
	}
	if reserved != len(reservations) {
		return domain.ErrStockReservationState
	}
	purgeAt := time.Now().UTC().Add(u.retention)
	changed, err := u.reservations.TransitionCheckout(
		ctx,
		checkoutID,
		model.StockReservationReserved,
		model.StockReservationCommitted,
		"payment_confirmed",
		purgeAt,
	)
	if err != nil {
		return fmt.Errorf("commit checkout reservations: %w", err)
	}
	if changed != int64(reserved) {
		return domain.ErrStockReservationState
	}
	if u.movements != nil {
		if err := u.movements.AppendMany(
			ctx,
			inventoryMovements(
				reservations,
				model.InventoryMovementCommitted,
				"payment_confirmed",
			),
		); err != nil {
			return fmt.Errorf("record committed inventory movements: %w", err)
		}
	}
	return nil
}

func (u *StockReservationUsecase) Release(
	ctx context.Context,
	checkoutID model.ID,
	reason string,
) error {
	reservations, err := u.reservations.FindByCheckout(ctx, checkoutID)
	if err != nil {
		return fmt.Errorf("find checkout reservations: %w", err)
	}
	if len(reservations) == 0 {
		return nil
	}
	reserved, committed, _ := reservationStatusCounts(reservations)
	if committed > 0 {
		return domain.ErrStockReservationState
	}
	if reserved == 0 {
		return nil
	}
	purgeAt := time.Now().UTC().Add(u.retention)
	changed, err := u.reservations.TransitionCheckout(
		ctx,
		checkoutID,
		model.StockReservationReserved,
		model.StockReservationReleased,
		reason,
		purgeAt,
	)
	if err != nil {
		return fmt.Errorf("release checkout reservations: %w", err)
	}
	if changed != int64(reserved) {
		return domain.ErrStockReservationState
	}
	for _, reservation := range reservations {
		if reservation.Status != model.StockReservationReserved {
			continue
		}
		if err := u.products.RestoreStock(
			ctx,
			reservation.ProductID,
			reservation.VariantID,
			reservation.Quantity,
		); err != nil {
			return fmt.Errorf("restore reserved product stock: %w", err)
		}
	}
	if u.movements != nil {
		if err := u.movements.AppendMany(
			ctx,
			inventoryMovements(reservations, model.InventoryMovementReleased, reason),
		); err != nil {
			return fmt.Errorf("record released inventory movements: %w", err)
		}
	}
	return nil
}

func inventoryMovements(
	reservations []model.StockReservation,
	movementType, reason string,
) []model.InventoryMovement {
	movements := make([]model.InventoryMovement, 0, len(reservations))
	for _, reservation := range reservations {
		if reservation.Status != model.StockReservationReserved {
			continue
		}
		delta := 0
		switch movementType {
		case model.InventoryMovementReserved:
			delta = -reservation.Quantity
		case model.InventoryMovementReleased:
			delta = reservation.Quantity
		}
		movements = append(movements, model.InventoryMovement{
			ID: model.NewID(), ReservationID: reservation.ID,
			CheckoutID: reservation.CheckoutID, SellerID: reservation.SellerID,
			ProductID: reservation.ProductID, ProductName: reservation.ProductName,
			VariantID: reservation.VariantID, Quantity: reservation.Quantity,
			Delta: delta, Type: movementType, Reason: reason,
		})
	}
	return movements
}

func (u *StockReservationUsecase) ExpireCheckout(
	ctx context.Context,
	checkoutID model.ID,
	now time.Time,
) (bool, error) {
	due := func(checkout *model.CheckoutRequest) bool {
		return !checkout.ExpiresAt.IsZero() && !now.Before(checkout.ExpiresAt)
	}
	if u.payments != nil {
		checkout, err := u.checkouts.FindByID(ctx, checkoutID)
		if err != nil {
			return false, fmt.Errorf("find checkout to expire: %w", err)
		}
		if checkout == nil || checkout.PaymentStatus != model.PaymentStatusPending || !due(checkout) {
			return false, nil
		}
		if checkout.PaymentReference != "" {
			// The provider call stays outside the transaction. Once it
			// succeeds the intent cannot be paid, so releasing is safe.
			err := u.payments.CancelIntent(ctx, checkout.PaymentReference)
			if errors.Is(err, domain.ErrPaymentInProgress) {
				if u.recoverPayment != nil {
					if settled, err := u.recoverPayment(ctx, checkout.PaymentReference); err != nil || settled {
						return false, err
					}
				}
				// The provider is still taking the money: the stock stays
				// reserved until its webhook or the next look here decides.
				slog.InfoContext(ctx, "checkout expiry deferred while its payment is in progress",
					"checkout_id", checkout.ID.Hex())
				return false, nil
			}
			if err != nil {
				return false, fmt.Errorf("cancel expired checkout payment: %w", err)
			}
		}
	}
	return u.cancelPending(ctx, checkoutID, "checkout_expired", model.CancelReasonExpired, due)
}

// CancelCheckout cancels an unpaid checkout and every order it created,
// releasing reserved stock and coupons exactly like an expiry. It reports
// false when the checkout was no longer pending. The release reason goes to
// the stock ledger, the cancel reason (or none) to the orders.
func (u *StockReservationUsecase) CancelCheckout(
	ctx context.Context,
	checkoutID model.ID,
	releaseReason, cancelReason string,
) (bool, error) {
	return u.cancelPending(ctx, checkoutID, releaseReason, cancelReason, func(*model.CheckoutRequest) bool { return true })
}

func (u *StockReservationUsecase) cancelPending(
	ctx context.Context,
	checkoutID model.ID,
	releaseReason, cancelReason string,
	due func(*model.CheckoutRequest) bool,
) (bool, error) {
	cancelled := false
	err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		checkout, err := u.checkouts.FindByID(txCtx, checkoutID)
		if err != nil {
			return fmt.Errorf("find checkout to cancel: %w", err)
		}
		if checkout == nil || checkout.PaymentStatus != model.PaymentStatusPending || !due(checkout) {
			return nil
		}
		changed, err := u.checkouts.TransitionPaymentStatus(
			txCtx,
			checkout.ID,
			model.PaymentStatusPending,
			model.PaymentStatusFailed,
		)
		if err != nil {
			return fmt.Errorf("cancel checkout status: %w", err)
		}
		if !changed {
			return nil
		}
		if err := u.Release(txCtx, checkout.ID, releaseReason); err != nil {
			return err
		}
		if err := u.orders.CancelByIDs(
			txCtx, checkout.OrderIDs, checkout.PaymentProvider, checkout.PaymentReference, cancelReason,
		); err != nil {
			return fmt.Errorf("cancel checkout orders: %w", err)
		}
		if u.coupons != nil {
			if err := u.coupons.ReleaseCheckout(txCtx, checkout.Key); err != nil {
				return fmt.Errorf("release cancelled checkout coupons: %w", err)
			}
		}
		if u.flashSales != nil {
			if err := u.flashSales.ReleaseCheckout(txCtx, checkout.ID); err != nil {
				return fmt.Errorf("release cancelled checkout flash sale units: %w", err)
			}
		}
		if u.points != nil {
			if err := u.points.ReleaseCheckout(txCtx, checkout.ID); err != nil {
				return fmt.Errorf("release cancelled checkout points: %w", err)
			}
		}
		cancelled = true
		return nil
	})
	return cancelled, err
}

func (u *StockReservationUsecase) ExpireDue(
	ctx context.Context,
	now time.Time,
	limit int,
) (int, error) {
	checkoutIDs, err := u.reservations.FindExpiredCheckoutIDs(ctx, now, limit)
	if err != nil {
		return 0, fmt.Errorf("find expired stock reservations: %w", err)
	}
	u.work.Polled(WorkerReservationExpiry)
	processed := 0
	var expirationErrors []error
	for _, checkoutID := range checkoutIDs {
		if err := ctx.Err(); err != nil {
			return processed, errors.Join(append(expirationErrors, err)...)
		}
		itemCtx, done := u.work.Started(ctx, WorkerReservationExpiry)
		expired, err := u.ExpireCheckout(itemCtx, checkoutID, now)
		done(err)
		if err != nil {
			expirationErrors = append(
				expirationErrors,
				fmt.Errorf("expire checkout %s: %w", checkoutID.Hex(), err),
			)
			continue
		}
		if expired {
			processed++
		}
	}
	return processed, errors.Join(expirationErrors...)
}

func reservationStatusCounts(
	reservations []model.StockReservation,
) (reserved, committed, released int) {
	for _, reservation := range reservations {
		switch reservation.Status {
		case model.StockReservationReserved:
			reserved++
		case model.StockReservationCommitted:
			committed++
		case model.StockReservationReleased:
			released++
		}
	}
	return reserved, committed, released
}

type StockReservationExpiryWorker struct {
	reservations *StockReservationUsecase
	interval     time.Duration
}

func NewStockReservationExpiryWorker(
	reservations *StockReservationUsecase,
	interval time.Duration,
) *StockReservationExpiryWorker {
	if interval <= 0 {
		interval = 15 * time.Second
	}
	return &StockReservationExpiryWorker{
		reservations: reservations,
		interval:     interval,
	}
}

func (w *StockReservationExpiryWorker) Run(ctx context.Context) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		processed, err := w.reservations.ExpireDue(
			ctx,
			time.Now().UTC(),
			reservationExpiryBatchSize,
		)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, "stock reservation expiration failed", "error", err)
		}
		delay := w.interval
		if processed == reservationExpiryBatchSize {
			delay = 0
		}
		timer.Reset(delay)
	}
}

// Outcomes of reconciling one checkout's reservations.
const (
	ReservationReconcileReleased  = "released"
	ReservationReconcileCommitted = "committed"
	ReservationReconcileWaiting   = "waiting_for_payment"
	ReservationReconcileNotDue    = "not_due"
	ReservationReconcileNothing   = "nothing_to_do"
)

// Reconcile settles a checkout whose reservations are still held, the way
// the payment and expiry paths would have: an expired unpaid checkout goes
// through expiry (cancelling its provider payment first, and waiting if the
// provider is already taking the money); a paid or refunded checkout commits
// its leftover reservations; a failed one releases them. Admins use it for
// reservations the expiry worker keeps skipping.
func (u *StockReservationUsecase) Reconcile(
	ctx context.Context,
	checkoutID model.ID,
	now time.Time,
) (string, error) {
	checkout, err := u.checkouts.FindByID(ctx, checkoutID)
	if err != nil {
		return "", fmt.Errorf("find checkout to reconcile: %w", err)
	}
	if checkout == nil {
		return "", domain.ErrNotFound
	}
	reservations, err := u.reservations.FindByCheckout(ctx, checkoutID)
	if err != nil {
		return "", fmt.Errorf("find checkout reservations: %w", err)
	}
	if reserved, _, _ := reservationStatusCounts(reservations); reserved == 0 {
		return ReservationReconcileNothing, nil
	}
	switch checkout.PaymentStatus {
	case model.PaymentStatusPending:
		if checkout.ExpiresAt.IsZero() || now.Before(checkout.ExpiresAt) {
			return ReservationReconcileNotDue, nil
		}
		released, err := u.ExpireCheckout(ctx, checkoutID, now)
		if err != nil {
			return "", err
		}
		if released {
			return ReservationReconcileReleased, nil
		}
		return ReservationReconcileWaiting, nil
	case model.PaymentStatusPaid, model.PaymentStatusRefunded:
		err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
			return u.Commit(txCtx, checkoutID)
		})
		if err != nil {
			return "", err
		}
		return ReservationReconcileCommitted, nil
	case model.PaymentStatusFailed:
		err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
			return u.Release(txCtx, checkoutID, "reconciled_after_failed_payment")
		})
		if err != nil {
			return "", err
		}
		return ReservationReconcileReleased, nil
	}
	return ReservationReconcileNothing, nil
}
