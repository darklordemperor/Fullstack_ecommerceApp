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

var (
	ErrPaymentNotFound = errors.New("payment not found")
	ErrPaymentMismatch = errors.New("payment amount does not match checkout")
	ErrMockPaymentOff  = errors.New("mock payment confirmation is disabled")
	ErrPaymentEventID  = errors.New("payment event id is missing")
)

type PaymentSession struct {
	Provider       string   `json:"provider"`
	PublishableKey string   `json:"publishable_key,omitempty"`
	ClientSecret   string   `json:"client_secret"`
	Reference      string   `json:"reference"`
	Status         string   `json:"status"`
	IsMock         bool     `json:"is_mock"`
	CheckoutID     string   `json:"-"`
	OrderIDs       []string `json:"-"`
}

type RefundEventReconciler interface {
	ReconcileProviderRefund(context.Context, domain.RefundEvent) error
}

type PaymentUsecase struct {
	gateway        domain.PaymentGateway
	checkouts      domain.CheckoutRequestRepository
	orders         domain.OrderRepository
	tx             domain.TransactionManager
	notifications  domain.NotificationRepository
	coupons        domain.CouponRepository
	flashSales     flashSaleSettler
	points         pointsReleaser
	products       domain.ProductRepository
	inventory      *StockReservationUsecase
	events         domain.PaymentWebhookEventRepository
	refunds        RefundEventReconciler
	orderCheckouts domain.CheckoutStatusRepository
	eventRetention time.Duration
	observeResult  func(result string)
}

// Payment results reported to WithResultObserver.
const (
	PaymentResultPaid     = "paid"
	PaymentResultFailed   = "failed"
	PaymentResultMismatch = "mismatch"
	PaymentResultError    = "error"
	// Paid, but learned by asking the provider: its webhook never arrived.
	PaymentResultRecovered = "recovered"
)

// WithResultObserver counts settled payments and refused provider events,
// once each: only after their transaction committed.
func (u *PaymentUsecase) WithResultObserver(observe func(result string)) *PaymentUsecase {
	u.observeResult = observe
	return u
}

func (u *PaymentUsecase) reportResult(settled string, err error) {
	if u.observeResult == nil {
		return
	}
	switch {
	case errors.Is(err, ErrPaymentMismatch):
		u.observeResult(PaymentResultMismatch)
	case err != nil:
		u.observeResult(PaymentResultError)
	case settled != "":
		u.observeResult(settled)
	}
}

// settledBy is the result an applied status reports: none when the checkout
// was settled before (a repeated event) or the status settles nothing.
func settledBy(before, status string) string {
	if before != model.PaymentStatusPending {
		return ""
	}
	switch status {
	case model.PaymentStatusPaid:
		return PaymentResultPaid
	case model.PaymentStatusFailed:
		return PaymentResultFailed
	}
	return ""
}

// WithOrderCheckouts enables the customer's per-order cancel and pay-again
// actions, which find the checkout that created an owned order.
func (u *PaymentUsecase) WithOrderCheckouts(
	orderCheckouts domain.CheckoutStatusRepository,
) *PaymentUsecase {
	u.orderCheckouts = orderCheckouts
	return u
}

func (u *PaymentUsecase) WithInventoryReconciliation(
	inventory *StockReservationUsecase,
	events domain.PaymentWebhookEventRepository,
	eventRetention time.Duration,
) *PaymentUsecase {
	if eventRetention <= 0 {
		eventRetention = 90 * 24 * time.Hour
	}
	u.inventory = inventory
	u.events = events
	u.eventRetention = eventRetention
	if inventory != nil {
		inventory.recoverPayment = u.recoverPayment
	}
	return u
}

func (u *PaymentUsecase) WithRefundReconciliation(
	refunds RefundEventReconciler,
) *PaymentUsecase {
	u.refunds = refunds
	return u
}

func (u *PaymentUsecase) WithProductSales(
	products domain.ProductRepository,
) *PaymentUsecase {
	u.products = products
	return u
}

type flashSaleSettler interface {
	RedeemCheckout(ctx context.Context, checkoutID model.ID) error
	ReleaseCheckout(ctx context.Context, checkoutID model.ID) error
}

// WithPoints gives the points of a failed payment's checkout back.
func (u *PaymentUsecase) WithPoints(points pointsReleaser) *PaymentUsecase {
	u.points = points
	return u
}

// WithFlashSales keeps a paid checkout's flash sale units sold and returns
// a failed one's to the sale.
func (u *PaymentUsecase) WithFlashSales(sales flashSaleSettler) *PaymentUsecase {
	u.flashSales = sales
	return u
}

func (u *PaymentUsecase) WithCoupons(
	coupons domain.CouponRepository,
) *PaymentUsecase {
	u.coupons = coupons
	return u
}

func NewPaymentUsecase(
	gateway domain.PaymentGateway,
	checkouts domain.CheckoutRequestRepository,
	orders domain.OrderRepository,
	tx domain.TransactionManager,
	optionalNotifications ...domain.NotificationRepository,
) *PaymentUsecase {
	var notifications domain.NotificationRepository
	if len(optionalNotifications) > 0 {
		notifications = optionalNotifications[0]
	}
	return &PaymentUsecase{
		gateway: gateway, checkouts: checkouts, orders: orders, tx: tx,
		notifications: notifications,
	}
}

func (u *PaymentUsecase) Prepare(
	ctx context.Context,
	userID model.ID,
	idempotencyKey string,
) (*PaymentSession, error) {
	checkout, err := u.checkouts.Find(ctx, userID, idempotencyKey)
	if err != nil {
		return nil, err
	}
	if checkout == nil {
		return nil, ErrPaymentNotFound
	}
	switch checkout.PaymentStatus {
	case model.PaymentStatusPending:
	case model.PaymentStatusFailed:
		return nil, domain.ErrCheckoutClosed
	default:
		// Paid while the client missed the answer: report that, never an
		// expiry, or the customer would buy the same things again.
		return u.session(checkout), nil
	}
	session, err := u.prepare(ctx, checkout)
	switch {
	case errors.Is(err, domain.ErrStockReservationExpired):
		return nil, domain.ErrCheckoutClosed
	case errors.Is(err, domain.ErrOrderNotPending):
		// Expiry just learned that it was paid.
		checkout, err := u.checkouts.Find(ctx, userID, idempotencyKey)
		if err != nil || checkout == nil {
			return nil, err
		}
		return u.session(checkout), nil
	}
	return session, err
}

// PrepareOrder returns the payment session of the unpaid checkout that
// created an owned order, so a customer who closed the payment sheet can pay
// again before the stock reservation expires. One checkout can create one
// order per seller; paying covers all of them.
func (u *PaymentUsecase) PrepareOrder(
	ctx context.Context,
	userID, orderID model.ID,
) (*PaymentSession, error) {
	checkout, err := u.orderCheckout(ctx, userID, orderID)
	if err != nil {
		return nil, err
	}
	if checkout.PaymentStatus != model.PaymentStatusPending {
		return nil, domain.ErrOrderNotPending
	}
	return u.prepare(ctx, checkout)
}

// CancelOrder cancels the unpaid checkout that created an owned order and
// returns the IDs of every order it cancelled. The provider payment is
// cancelled first, so a payment that is already processing is refused
// instead of succeeding after the stock was released. Cancelling an order
// that is already cancelled succeeds and keeps its reason.
func (u *PaymentUsecase) CancelOrder(
	ctx context.Context,
	userID, orderID model.ID,
	reason string,
) ([]model.ID, error) {
	if reason != "" && !model.ValidCustomerCancelReason(reason) {
		return nil, domain.ErrInvalidCancelReason
	}
	if u.inventory == nil {
		return nil, errors.New("order cancellation needs inventory reconciliation")
	}
	checkout, err := u.orderCheckout(ctx, userID, orderID)
	if err != nil {
		return nil, err
	}
	switch checkout.PaymentStatus {
	case model.PaymentStatusFailed:
		return checkout.OrderIDs, nil
	case model.PaymentStatusPending:
	default:
		return nil, domain.ErrOrderNotPending
	}
	if checkout.PaymentReference != "" {
		err := u.gateway.CancelIntent(ctx, checkout.PaymentReference)
		if errors.Is(err, domain.ErrPaymentInProgress) {
			settled, recoverErr := u.recoverPayment(ctx, checkout.PaymentReference)
			if recoverErr != nil {
				slog.ErrorContext(ctx, "payment recovery failed", "error", recoverErr)
			} else if settled {
				return nil, domain.ErrOrderNotPending
			}
		}
		if err != nil {
			return nil, err
		}
	}
	cancelled, err := u.inventory.CancelCheckout(ctx, checkout.ID, "customer_cancelled", reason)
	if err != nil {
		return nil, err
	}
	if !cancelled {
		// Another request changed the checkout first: an expiry or a second
		// cancel leaves it failed (fine); a confirmed payment does not.
		latest, err := u.checkouts.FindByID(ctx, checkout.ID)
		if err != nil {
			return nil, err
		}
		if latest == nil || latest.PaymentStatus != model.PaymentStatusFailed {
			return nil, domain.ErrOrderNotPending
		}
	}
	return checkout.OrderIDs, nil
}

func (u *PaymentUsecase) orderCheckout(
	ctx context.Context,
	userID, orderID model.ID,
) (*model.CheckoutRequest, error) {
	if u.orderCheckouts == nil {
		return nil, domain.ErrNotFound
	}
	checkout, err := u.orderCheckouts.FindByOrder(ctx, userID, orderID)
	if err != nil {
		return nil, err
	}
	if checkout == nil {
		return nil, domain.ErrNotFound
	}
	return checkout, nil
}

func (u *PaymentUsecase) prepare(
	ctx context.Context,
	checkout *model.CheckoutRequest,
) (*PaymentSession, error) {
	if !checkout.ExpiresAt.IsZero() && !time.Now().UTC().Before(checkout.ExpiresAt) {
		return nil, u.expire(ctx, checkout)
	}
	if checkout.PaymentReference == "" {
		intent, err := u.gateway.CreateIntent(
			ctx, checkout.TotalSatang, checkout.ID.Hex(), checkout.Key,
		)
		if err != nil {
			return nil, err
		}
		if err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
			if err := u.checkouts.SetPayment(
				txCtx, checkout.ID, u.gateway.Provider(), intent.Reference,
				intent.ClientSecret, model.PaymentStatusPending,
			); err != nil {
				return err
			}
			return u.orders.UpdatePaymentByIDs(
				txCtx, checkout.OrderIDs, u.gateway.Provider(), intent.Reference,
				model.PaymentStatusPending, model.OrderStatusPendingPayment,
			)
		}); err != nil {
			return nil, err
		}
		checkout.PaymentProvider = u.gateway.Provider()
		checkout.PaymentReference = intent.Reference
		checkout.PaymentClientSecret = intent.ClientSecret
		checkout.PaymentStatus = model.PaymentStatusPending
	}
	return u.session(checkout), nil
}

func (u *PaymentUsecase) session(checkout *model.CheckoutRequest) *PaymentSession {
	orderIDs := make([]string, len(checkout.OrderIDs))
	for index, orderID := range checkout.OrderIDs {
		orderIDs[index] = orderID.Hex()
	}
	return &PaymentSession{
		Provider: checkout.PaymentProvider, PublishableKey: u.gateway.PublishableKey(),
		ClientSecret: checkout.PaymentClientSecret, Reference: checkout.PaymentReference,
		Status: checkout.PaymentStatus, IsMock: u.gateway.IsMock(),
		CheckoutID: checkout.ID.Hex(), OrderIDs: orderIDs,
	}
}

func (u *PaymentUsecase) ConfirmMock(
	ctx context.Context,
	userID model.ID,
	reference string,
) error {
	if !u.gateway.IsMock() {
		return ErrMockPaymentOff
	}
	checkout, err := u.checkouts.FindByPaymentReference(ctx, reference)
	if err != nil {
		return err
	}
	if checkout == nil || checkout.UserID != userID {
		return ErrPaymentNotFound
	}
	if !checkout.ExpiresAt.IsZero() && !time.Now().UTC().Before(checkout.ExpiresAt) {
		return u.expire(ctx, checkout)
	}
	before := checkout.PaymentStatus
	err = u.applyPaymentStatus(ctx, checkout, model.PaymentStatusPaid)
	u.reportResult(settledBy(before, model.PaymentStatusPaid), err)
	return err
}

func (u *PaymentUsecase) HandleWebhook(ctx context.Context, payload []byte, signature string) error {
	event, err := u.gateway.ParseWebhook(payload, signature)
	if err != nil {
		return err
	}
	if event == nil || (event.Payment == nil && event.Refund == nil) {
		return nil
	}
	if event.ID == "" {
		return ErrPaymentEventID
	}
	reference, status := "", ""
	switch event.Kind {
	case domain.ProviderWebhookKindPayment:
		if event.Payment == nil {
			return ErrPaymentMismatch
		}
		reference = event.Payment.Reference
		status = event.Payment.Status
	case domain.ProviderWebhookKindRefund:
		if event.Refund == nil {
			return domain.ErrRefundProviderMismatch
		}
		reference = event.Refund.Reference
		status = event.Refund.Status
	default:
		return nil
	}
	if reference == "" || status == "" {
		return nil
	}
	settled := ""
	err = u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		// The transaction may run again after a write conflict.
		settled = ""
		if u.events != nil {
			recorded, err := u.events.Record(txCtx, model.PaymentWebhookEvent{
				ID: event.ID, Provider: u.gateway.Provider(),
				Kind: event.Kind, Reference: reference, Status: status,
				ReceivedAt: time.Now().UTC(),
				PurgeAt:    time.Now().UTC().Add(u.eventRetention),
			})
			if err != nil {
				return fmt.Errorf("record payment webhook event: %w", err)
			}
			if !recorded {
				return nil
			}
		}
		if event.Kind == domain.ProviderWebhookKindRefund {
			if u.refunds == nil {
				return domain.ErrRefundProviderUnavailable
			}
			return u.refunds.ReconcileProviderRefund(txCtx, *event.Refund)
		}
		var err error
		settled, err = u.applyPaymentEvent(txCtx, event.Payment)
		return err
	})
	if event.Kind == domain.ProviderWebhookKindPayment {
		u.reportResult(settled, err)
	}
	return err
}

func (u *PaymentUsecase) applyPaymentStatus(
	ctx context.Context,
	checkout *model.CheckoutRequest,
	paymentStatus string,
) error {
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		return u.applyPaymentStatusInTransaction(txCtx, checkout, paymentStatus)
	})
}

func (u *PaymentUsecase) applyPaymentStatusInTransaction(
	ctx context.Context,
	checkout *model.CheckoutRequest,
	paymentStatus string,
) error {
	if checkout.PaymentStatus == model.PaymentStatusPaid {
		return nil
	}
	if checkout.PaymentStatus == model.PaymentStatusFailed {
		if paymentStatus == model.PaymentStatusFailed {
			return nil
		}
		return domain.ErrStockReservationExpired
	}
	if paymentStatus != model.PaymentStatusPaid &&
		paymentStatus != model.PaymentStatusFailed {
		return nil
	}
	if paymentStatus == model.PaymentStatusPaid && u.inventory != nil {
		if err := u.inventory.Commit(ctx, checkout.ID); err != nil {
			return err
		}
	}
	changed, err := u.checkouts.TransitionPaymentStatus(
		ctx,
		checkout.ID,
		model.PaymentStatusPending,
		paymentStatus,
	)
	if err != nil {
		return err
	}
	if !changed {
		return domain.ErrStockReservationState
	}
	if paymentStatus == model.PaymentStatusFailed && u.inventory != nil {
		if err := u.inventory.Release(ctx, checkout.ID, "payment_failed"); err != nil {
			return err
		}
	}
	if paymentStatus == model.PaymentStatusFailed {
		err = u.orders.CancelByIDs(
			ctx, checkout.OrderIDs, checkout.PaymentProvider,
			checkout.PaymentReference, model.CancelReasonPaymentFailed,
		)
	} else {
		err = u.orders.UpdatePaymentByIDs(
			ctx, checkout.OrderIDs, checkout.PaymentProvider,
			checkout.PaymentReference, paymentStatus, model.OrderStatusPaid,
		)
	}
	if err != nil {
		return err
	}
	if u.coupons != nil {
		switch paymentStatus {
		case model.PaymentStatusPaid:
			if err := u.coupons.RedeemCheckout(
				ctx, checkout.Key,
			); err != nil {
				return err
			}
		case model.PaymentStatusFailed:
			if err := u.coupons.ReleaseCheckout(
				ctx, checkout.Key,
			); err != nil {
				return err
			}
		}
	}
	if u.points != nil && paymentStatus == model.PaymentStatusFailed {
		if err := u.points.ReleaseCheckout(ctx, checkout.ID); err != nil {
			return fmt.Errorf("release points: %w", err)
		}
	}
	if u.flashSales != nil {
		settle := u.flashSales.ReleaseCheckout
		if paymentStatus == model.PaymentStatusPaid {
			settle = u.flashSales.RedeemCheckout
		}
		if err := settle(ctx, checkout.ID); err != nil {
			return fmt.Errorf("settle flash sale units: %w", err)
		}
	}
	if paymentStatus == model.PaymentStatusPaid &&
		u.products != nil {
		if err := u.products.RecordPaidSales(
			ctx, checkout.ID, checkout.OrderIDs,
		); err != nil {
			return err
		}
	}
	if paymentStatus != model.PaymentStatusPaid ||
		u.notifications == nil {
		return nil
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: checkout.UserID, Type: model.NotificationTypePayment,
		Title: "Payment confirmed",
		Body:  "Your payment was confirmed and the seller can begin processing the order.",
		Data: map[string]string{
			"checkout_id":       checkout.ID.Hex(),
			"payment_reference": checkout.PaymentReference,
		},
	}})
}

// expire cancels an unpaid checkout whose reservation ran out and returns
// the error the customer should see: the reservation expired, or the
// provider is already processing the payment and its webhook decides.
func (u *PaymentUsecase) expire(ctx context.Context, checkout *model.CheckoutRequest) error {
	if u.inventory == nil {
		return domain.ErrStockReservationExpired
	}
	expired, err := u.inventory.ExpireCheckout(ctx, checkout.ID, time.Now().UTC())
	if err != nil {
		return err
	}
	if !expired {
		latest, err := u.checkouts.FindByID(ctx, checkout.ID)
		if err != nil {
			return err
		}
		if latest != nil && latest.PaymentStatus == model.PaymentStatusPending {
			return domain.ErrPaymentInProgress
		}
		if latest != nil && latest.PaymentStatus != model.PaymentStatusFailed {
			return domain.ErrOrderNotPending
		}
	}
	return domain.ErrStockReservationExpired
}
