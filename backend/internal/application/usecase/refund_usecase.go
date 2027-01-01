package usecase

import (
	"context"
	"fmt"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type RefundUsecase struct {
	refunds       domain.RefundRepository
	orders        domain.OrderRepository
	notifications domain.NotificationRepository
	gateway       domain.RefundGateway
	reversals     refundRecorder
}

type refundRecorder interface {
	RecordRefund(ctx context.Context, orderID model.ID) error
}

// WithPayouts books each completed refund as a seller ledger reversal.
func (u *RefundUsecase) WithPayouts(reversals refundRecorder) *RefundUsecase {
	u.reversals = reversals
	return u
}

func NewRefundUsecase(
	refunds domain.RefundRepository,
	orders domain.OrderRepository,
	notifications domain.NotificationRepository,
) *RefundUsecase {
	return &RefundUsecase{
		refunds: refunds, orders: orders, notifications: notifications,
	}
}

func (u *RefundUsecase) WithProvider(gateway domain.RefundGateway) *RefundUsecase {
	u.gateway = gateway
	return u
}

func (u *RefundUsecase) Create(
	ctx context.Context,
	customerID, orderID model.ID,
	reason string,
) (*model.RefundRequest, error) {
	reason = strings.TrimSpace(reason)
	if len(reason) < 20 || len(reason) > 2_000 {
		return nil, domain.ErrRefundIneligible
	}
	order, err := u.orders.FindByCustomerAndID(ctx, customerID, orderID)
	if err != nil {
		return nil, err
	}
	if order == nil {
		return nil, domain.ErrNotFound
	}
	now := time.Now().UTC()
	if order.Status != model.OrderStatusDelivered || order.DeliveredAt == nil ||
		now.Sub(order.DeliveredAt.UTC()) > 30*24*time.Hour {
		return nil, domain.ErrRefundIneligible
	}
	return u.open(ctx, order, reason, order.TotalSatang, 0)
}

// CreateForReturn opens the refund request that ends a refund return the
// shop has received, for amountSatang (the order total, or a partial
// return's items less their share of discounts; itemsSatang is then their
// value before discounts, else 0), through the same checks, risk score
// and admin review as a customer's own request.
func (u *RefundUsecase) CreateForReturn(
	ctx context.Context,
	order *model.Order,
	reason string,
	amountSatang, itemsSatang int64,
) (*model.RefundRequest, error) {
	return u.open(ctx, order, reason, amountSatang, itemsSatang)
}

// createForShop opens the full refund of a paid order its shop cancelled. It
// needs no approval; RefundReconciliationWorker sends it to the provider.
func (u *RefundUsecase) createForShop(ctx context.Context, order *model.Order) (*model.RefundRequest, error) {
	if order.PaymentProvider == "" || order.PaymentReference == "" || order.TotalSatang < 1 {
		return nil, domain.ErrRefundIneligible
	}
	request := &model.RefundRequest{
		OrderID: order.ID, CustomerID: order.CustomerID,
		Reason: "The shop cancelled the order before shipping it.", Resolution: "Approved automatically.",
		Status: model.RefundStatusApprovedPendingProvider, RiskSignals: []string{}, ByShop: true,
		AmountSatang: order.TotalSatang, Currency: "thb",
		PaymentProvider: order.PaymentProvider, PaymentReference: order.PaymentReference,
	}
	if err := u.refunds.Create(ctx, request); err != nil {
		return nil, err
	}
	return request, nil
}

func (u *RefundUsecase) open(
	ctx context.Context,
	order *model.Order,
	reason string,
	amountSatang, itemsSatang int64,
) (*model.RefundRequest, error) {
	orderID, customerID := order.ID, order.CustomerID
	now := time.Now().UTC()
	if order.PaymentStatus != model.PaymentStatusPaid ||
		order.PaymentProvider == "" || order.PaymentReference == "" ||
		order.TotalSatang < 1 || amountSatang < 1 || amountSatang > order.TotalSatang {
		return nil, domain.ErrRefundIneligible
	}
	existing, err := u.refunds.FindByOrder(ctx, orderID)
	if err != nil {
		return nil, err
	}
	if existing != nil {
		return nil, domain.ErrRefundExists
	}
	since := now.Add(-90 * 24 * time.Hour)
	priorRefunds, err := u.refunds.CountByCustomer(ctx, customerID, since)
	if err != nil {
		return nil, err
	}
	deliveredOrders, err := u.orders.CountDeliveredByCustomer(ctx, customerID, since)
	if err != nil {
		return nil, err
	}
	score, signals := refundRisk(priorRefunds, deliveredOrders, amountSatang)
	status := model.RefundStatusPending
	if score >= 50 {
		status = model.RefundStatusManualReview
	}
	request := &model.RefundRequest{
		OrderID: orderID, CustomerID: customerID, Reason: reason,
		Status: status, RiskScore: score, RiskSignals: signals,
		AmountSatang: amountSatang, ItemsSatang: itemsSatang, Currency: "thb",
		PaymentProvider:  order.PaymentProvider,
		PaymentReference: order.PaymentReference,
	}
	if err := u.refunds.Create(ctx, request); err != nil {
		return nil, err
	}
	return request, nil
}

func refundRisk(priorRefunds, deliveredOrders int64, totalSatang int64) (int, []string) {
	score := 0
	signals := []string{}
	if priorRefunds >= 2 {
		score += 30
		signals = append(signals, "repeat_refund_requests")
	}
	if deliveredOrders >= 2 && priorRefunds*2 >= deliveredOrders {
		score += 35
		signals = append(signals, "high_refund_request_ratio")
	}
	if totalSatang >= 10_000_000 {
		score += 20
		signals = append(signals, "high_value_order")
	}
	if score > 100 {
		score = 100
	}
	return score, signals
}

func (u *RefundUsecase) CustomerRequests(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) ([]model.RefundRequest, model.PageMeta, error) {
	return u.refunds.PageByCustomer(ctx, customerID, page)
}

func (u *RefundUsecase) AdminRequests(
	ctx context.Context,
	status string,
	page, limit int,
) ([]model.RefundRequest, model.PageMeta, error) {
	return u.refunds.FindAll(ctx, strings.TrimSpace(status), page, limit)
}

// RequestProviderReconciliation schedules a status lookup for an existing
// provider refund. It deliberately never calls CreateRefund, preventing an
// operator retry from issuing a second financial refund.
func (u *RefundUsecase) RequestProviderReconciliation(
	ctx context.Context,
	id model.ID,
) error {
	request, err := u.refunds.FindByID(ctx, id)
	if err != nil {
		return err
	}
	if request == nil {
		return domain.ErrNotFound
	}
	if request.Status != model.RefundStatusApprovedPendingProvider ||
		request.ProviderRefundID == "" {
		return domain.ErrInvalidRefundStatus
	}
	updated, err := u.refunds.RequestProviderReconciliation(ctx, id, time.Now().UTC())
	if err != nil {
		return fmt.Errorf("request provider refund reconciliation: %w", err)
	}
	if !updated {
		return domain.ErrInvalidRefundStatus
	}
	return nil
}

func (u *RefundUsecase) Resolve(
	ctx context.Context,
	id model.ID,
	req model.ResolveRefundRequest,
) error {
	req.Status = strings.TrimSpace(req.Status)
	req.Resolution = strings.TrimSpace(req.Resolution)
	if (req.Status != model.RefundStatusApprovedPendingProvider &&
		req.Status != model.RefundStatusRejected) ||
		len(req.Resolution) < 5 || len(req.Resolution) > 2_000 {
		return domain.ErrInvalidRefundStatus
	}
	request, err := u.refunds.FindByID(ctx, id)
	if err != nil {
		return err
	}
	if request == nil {
		return domain.ErrNotFound
	}
	if req.Status == model.RefundStatusRejected {
		updated, err := u.refunds.TransitionStatus(
			ctx,
			id,
			[]string{model.RefundStatusPending, model.RefundStatusManualReview},
			model.RefundStatusRejected,
			req.Resolution,
		)
		if err != nil {
			return fmt.Errorf("reject refund request: %w", err)
		}
		if !updated {
			return domain.ErrInvalidRefundStatus
		}
		return u.notifyRefund(ctx, request, model.RefundStatusRejected)
	}
	if u.gateway == nil {
		return domain.ErrRefundProviderUnavailable
	}
	claimed := false
	if request.Status == model.RefundStatusPending ||
		request.Status == model.RefundStatusManualReview {
		claimed, err = u.refunds.TransitionStatus(
			ctx,
			id,
			[]string{model.RefundStatusPending, model.RefundStatusManualReview},
			model.RefundStatusApprovedPendingProvider,
			req.Resolution,
		)
		if err != nil {
			return fmt.Errorf("approve refund request: %w", err)
		}
		if !claimed {
			return domain.ErrInvalidRefundStatus
		}
	} else if request.Status != model.RefundStatusApprovedPendingProvider ||
		request.ProviderRefundID != "" {
		return domain.ErrInvalidRefundStatus
	}

	if err := u.submit(ctx, request); err != nil {
		return err
	}
	if claimed {
		return u.notifyRefund(ctx, request, model.RefundStatusApprovedPendingProvider)
	}
	return nil
}

// submit sends an approved refund to the provider. Its idempotency key makes
// a repeated call the same refund.
func (u *RefundUsecase) submit(ctx context.Context, request *model.RefundRequest) error {
	if u.gateway == nil {
		return domain.ErrRefundProviderUnavailable
	}
	result, err := u.gateway.CreateRefund(
		ctx,
		request.PaymentReference,
		request.AmountSatang,
		request.ID.Hex(),
		"refund:"+request.ID.Hex(),
	)
	if err != nil {
		return fmt.Errorf("submit refund to provider: %w", err)
	}
	if result == nil || result.Reference == "" ||
		result.AmountSatang != request.AmountSatang ||
		strings.ToLower(result.Currency) != request.Currency {
		return domain.ErrRefundProviderMismatch
	}
	now := time.Now().UTC()
	updated, err := u.refunds.SetProviderState(
		ctx,
		request.ID,
		u.gateway.Provider(),
		result.Reference,
		result.Status,
		result.FailureReason,
		now,
	)
	if err != nil {
		return fmt.Errorf("store provider refund: %w", err)
	}
	if !updated {
		return domain.ErrInvalidRefundStatus
	}
	return nil
}

func (u *RefundUsecase) ReconcileProviderRefund(
	ctx context.Context,
	event domain.RefundEvent,
) error {
	requestID, err := model.IDFromHex(event.RefundRequestID)
	if err != nil || event.Reference == "" {
		return domain.ErrRefundProviderMismatch
	}
	request, err := u.refunds.FindByID(ctx, requestID)
	if err != nil {
		return fmt.Errorf("find refund request for provider event: %w", err)
	}
	if request == nil {
		return domain.ErrNotFound
	}
	if request.PaymentReference != event.PaymentReference ||
		request.AmountSatang != event.AmountSatang ||
		request.Currency != strings.ToLower(event.Currency) ||
		(request.ProviderRefundID != "" && request.ProviderRefundID != event.Reference) {
		return domain.ErrRefundProviderMismatch
	}
	// Provider delivery is not ordered. Once a refund is terminal, accept later
	// events for the same immutable provider identity without regressing state.
	if request.Status == model.RefundStatusCompleted ||
		request.Status == model.RefundStatusProviderFailed {
		return nil
	}
	now := time.Now().UTC()
	stored, err := u.refunds.SetProviderState(
		ctx,
		request.ID,
		request.PaymentProvider,
		event.Reference,
		event.Status,
		event.FailureReason,
		now,
	)
	if err != nil {
		return fmt.Errorf("store refund provider event: %w", err)
	}
	if !stored {
		return domain.ErrInvalidRefundStatus
	}

	switch event.Status {
	case model.RefundProviderStatusPending,
		model.RefundProviderStatusRequiresAction:
		return nil
	case model.RefundProviderStatusSucceeded:
		completedAt := time.Now().UTC()
		updated, err := u.refunds.TransitionProviderStatus(
			ctx,
			request.ID,
			[]string{model.RefundStatusApprovedPendingProvider},
			model.RefundStatusCompleted,
			event.Status,
			"",
			&completedAt,
		)
		if err != nil {
			return fmt.Errorf("complete refund request: %w", err)
		}
		if !updated {
			return domain.ErrInvalidRefundStatus
		}
		// A partial refund (a return of some items) leaves the order
		// delivered and records what was paid back.
		var orderUpdated bool
		if request.ItemsSatang > 0 {
			orderUpdated, err = u.orders.MarkPartlyRefunded(
				ctx, request.OrderID, request.PaymentReference, request.AmountSatang, request.ItemsSatang,
			)
		} else {
			orderUpdated, err = u.orders.MarkRefunded(ctx, request.OrderID, request.PaymentReference)
		}
		if err != nil {
			return fmt.Errorf("mark refunded order: %w", err)
		}
		if !orderUpdated {
			return domain.ErrRefundProviderMismatch
		}
		if u.reversals != nil {
			if err := u.reversals.RecordRefund(ctx, request.OrderID); err != nil {
				return fmt.Errorf("book refund reversal: %w", err)
			}
		}
		return u.notifyRefund(ctx, request, model.RefundStatusCompleted)
	case model.RefundProviderStatusFailed,
		model.RefundProviderStatusCanceled:
		updated, err := u.refunds.TransitionProviderStatus(
			ctx,
			request.ID,
			[]string{model.RefundStatusApprovedPendingProvider},
			model.RefundStatusProviderFailed,
			event.Status,
			event.FailureReason,
			nil,
		)
		if err != nil {
			return fmt.Errorf("fail refund request: %w", err)
		}
		if !updated {
			return domain.ErrInvalidRefundStatus
		}
		return u.notifyRefund(ctx, request, model.RefundStatusProviderFailed)
	default:
		return domain.ErrRefundProviderMismatch
	}
}

func (u *RefundUsecase) notifyRefund(
	ctx context.Context,
	request *model.RefundRequest,
	status string,
) error {
	if u.notifications == nil {
		return nil
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: request.CustomerID, Type: model.NotificationTypeRefund,
		Title: "Refund request updated",
		Body:  "Your refund request status changed to " + status + ".",
		Data: map[string]string{
			"refund_request_id": request.ID.Hex(), "order_id": request.OrderID.Hex(),
			"status": status,
		},
	}})
}
