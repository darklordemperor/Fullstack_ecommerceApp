package usecase

import (
	"context"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestRefundCreateCapturesImmutablePaymentIdentity(t *testing.T) {
	_, orders := refundFixture()
	order := &orders.orders[0]
	refunds := newRefundRepositoryFake()
	uc := NewRefundUsecase(refunds, orders, nil)

	request, err := uc.Create(
		context.Background(), order.CustomerID, order.ID,
		"The delivered item arrived damaged and cannot be used.",
	)
	if err != nil {
		t.Fatalf("create refund request: %v", err)
	}
	if request.AmountSatang != order.TotalSatang || request.Currency != "thb" ||
		request.PaymentProvider != order.PaymentProvider ||
		request.PaymentReference != order.PaymentReference {
		t.Fatalf("refund did not capture immutable payment identity: %+v", request)
	}
}

func TestRefundApprovalSubmitsIdempotentProviderRequest(t *testing.T) {
	request, orders := refundFixture()
	refunds := newRefundRepositoryFake(request)
	gateway := &refundGatewayFake{result: &domain.RefundResult{
		Reference: "re_provider_42", Status: model.RefundProviderStatusPending,
		AmountSatang: request.AmountSatang, Currency: request.Currency,
	}}
	uc := NewRefundUsecase(refunds, orders, nil).WithProvider(gateway)

	err := uc.Resolve(context.Background(), request.ID, model.ResolveRefundRequest{
		Status: model.RefundStatusApprovedPendingProvider, Resolution: "Approved after review",
	})
	if err != nil {
		t.Fatalf("approve refund: %v", err)
	}
	if gateway.calls != 1 || gateway.paymentReference != request.PaymentReference ||
		gateway.amountSatang != request.AmountSatang ||
		gateway.requestID != request.ID.Hex() ||
		gateway.idempotencyKey != "refund:"+request.ID.Hex() {
		t.Fatalf("unexpected provider request: %+v", gateway)
	}
	stored, _ := refunds.FindByID(context.Background(), request.ID)
	if stored.Status != model.RefundStatusApprovedPendingProvider ||
		stored.ProviderRefundID != "re_provider_42" ||
		stored.ProviderStatus != model.RefundProviderStatusPending ||
		stored.ProviderRequestedAt == nil {
		t.Fatalf("provider identity was not persisted: %+v", stored)
	}
}

func TestRefundApprovalRejectsMismatchedProviderResponse(t *testing.T) {
	request, orders := refundFixture()
	refunds := newRefundRepositoryFake(request)
	gateway := &refundGatewayFake{result: &domain.RefundResult{
		Reference: "re_wrong_amount", Status: model.RefundProviderStatusPending,
		AmountSatang: request.AmountSatang - 1, Currency: request.Currency,
	}}
	uc := NewRefundUsecase(refunds, orders, nil).WithProvider(gateway)

	err := uc.Resolve(context.Background(), request.ID, model.ResolveRefundRequest{
		Status: model.RefundStatusApprovedPendingProvider, Resolution: "Approved after review",
	})
	if err != domain.ErrRefundProviderMismatch {
		t.Fatalf("expected provider mismatch, got %v", err)
	}
	stored, _ := refunds.FindByID(context.Background(), request.ID)
	if stored.ProviderRefundID != "" {
		t.Fatalf("mismatched provider identity must not be stored: %+v", stored)
	}
}

func TestRefundSucceededWebhookCompletesRequestAndOrder(t *testing.T) {
	request, orders := refundFixture()
	request.Status = model.RefundStatusApprovedPendingProvider
	request.ProviderRefundID = "re_provider_42"
	request.ProviderStatus = model.RefundProviderStatusPending
	refunds := newRefundRepositoryFake(request)
	uc := NewRefundUsecase(refunds, orders, nil)

	err := uc.ReconcileProviderRefund(context.Background(), domain.RefundEvent{
		RefundRequestID: request.ID.Hex(), Reference: request.ProviderRefundID,
		PaymentReference: request.PaymentReference, Status: model.RefundProviderStatusSucceeded,
		AmountSatang: request.AmountSatang, Currency: request.Currency,
	})
	if err != nil {
		t.Fatalf("reconcile successful refund: %v", err)
	}
	stored, _ := refunds.FindByID(context.Background(), request.ID)
	if stored.Status != model.RefundStatusCompleted ||
		stored.ProviderStatus != model.RefundProviderStatusSucceeded || stored.CompletedAt == nil {
		t.Fatalf("refund was not completed: %+v", stored)
	}
	if orders.orders[0].Status != model.OrderStatusRefunded ||
		orders.orders[0].PaymentStatus != model.PaymentStatusRefunded {
		t.Fatalf("order was not marked refunded: %+v", orders.orders[0])
	}
	if err := uc.ReconcileProviderRefund(context.Background(), domain.RefundEvent{
		RefundRequestID: request.ID.Hex(), Reference: request.ProviderRefundID,
		PaymentReference: request.PaymentReference, Status: model.RefundProviderStatusPending,
		AmountSatang: request.AmountSatang, Currency: request.Currency,
	}); err != nil {
		t.Fatalf("late non-terminal event must not regress completed state: %v", err)
	}
}

func TestRefundFailedWebhookPreservesPaidOrder(t *testing.T) {
	request, orders := refundFixture()
	request.Status = model.RefundStatusApprovedPendingProvider
	request.ProviderRefundID = "re_provider_42"
	request.ProviderStatus = model.RefundProviderStatusPending
	refunds := newRefundRepositoryFake(request)
	uc := NewRefundUsecase(refunds, orders, nil)

	err := uc.ReconcileProviderRefund(context.Background(), domain.RefundEvent{
		RefundRequestID: request.ID.Hex(), Reference: request.ProviderRefundID,
		PaymentReference: request.PaymentReference, Status: model.RefundProviderStatusFailed,
		AmountSatang: request.AmountSatang, Currency: request.Currency,
		FailureReason: "lost_or_stolen_card",
	})
	if err != nil {
		t.Fatalf("reconcile failed refund: %v", err)
	}
	stored, _ := refunds.FindByID(context.Background(), request.ID)
	if stored.Status != model.RefundStatusProviderFailed ||
		stored.ProviderFailureReason != "lost_or_stolen_card" || stored.CompletedAt != nil {
		t.Fatalf("failed refund state was not preserved: %+v", stored)
	}
	if orders.orders[0].Status != model.OrderStatusDelivered ||
		orders.orders[0].PaymentStatus != model.PaymentStatusPaid {
		t.Fatalf("failed refund must leave paid order unchanged: %+v", orders.orders[0])
	}
}

func TestRefundWebhookRejectsPaymentIdentityMismatch(t *testing.T) {
	request, orders := refundFixture()
	request.Status = model.RefundStatusApprovedPendingProvider
	request.ProviderRefundID = "re_provider_42"
	refunds := newRefundRepositoryFake(request)
	uc := NewRefundUsecase(refunds, orders, nil)

	err := uc.ReconcileProviderRefund(context.Background(), domain.RefundEvent{
		RefundRequestID: request.ID.Hex(), Reference: request.ProviderRefundID,
		PaymentReference: "pi_different", Status: model.RefundProviderStatusSucceeded,
		AmountSatang: request.AmountSatang, Currency: request.Currency,
	})
	if err != domain.ErrRefundProviderMismatch {
		t.Fatalf("expected payment identity mismatch, got %v", err)
	}
}

func refundFixture() (*model.RefundRequest, *checkoutOrderRepo) {
	now := time.Now().UTC()
	request := &model.RefundRequest{
		ID: model.NewID(), OrderID: model.NewID(), CustomerID: model.NewID(),
		Status: model.RefundStatusPending, AmountSatang: 19_900, Currency: "thb",
		PaymentProvider: "stripe", PaymentReference: "pi_paid_42",
		CreatedAt: now, UpdatedAt: now,
	}
	orders := &checkoutOrderRepo{orders: []model.Order{{
		ID: request.OrderID, CustomerID: request.CustomerID,
		Status: model.OrderStatusDelivered, PaymentStatus: model.PaymentStatusPaid,
		PaymentProvider: request.PaymentProvider, PaymentReference: request.PaymentReference,
		TotalSatang: request.AmountSatang, DeliveredAt: &now,
	}}}
	return request, orders
}

type refundGatewayFake struct {
	result           *domain.RefundResult
	getResult        *domain.RefundResult
	err              error
	calls            int
	paymentReference string
	amountSatang     int64
	requestID        string
	idempotencyKey   string
}

func (*refundGatewayFake) Provider() string { return "stripe" }

func (g *refundGatewayFake) CreateRefund(
	_ context.Context,
	paymentReference string,
	amountSatang int64,
	requestID, idempotencyKey string,
) (*domain.RefundResult, error) {
	g.calls++
	g.paymentReference = paymentReference
	g.amountSatang = amountSatang
	g.requestID = requestID
	g.idempotencyKey = idempotencyKey
	return g.result, g.err
}

func (g *refundGatewayFake) GetRefund(
	_ context.Context,
	_ string,
) (*domain.RefundResult, error) {
	if g.getResult != nil {
		return g.getResult, g.err
	}
	return g.result, g.err
}

type refundRepositoryFake struct {
	items map[model.ID]*model.RefundRequest
}

func newRefundRepositoryFake(items ...*model.RefundRequest) *refundRepositoryFake {
	repo := &refundRepositoryFake{items: make(map[model.ID]*model.RefundRequest, len(items))}
	for _, item := range items {
		copy := *item
		repo.items[item.ID] = &copy
	}
	return repo
}

func (r *refundRepositoryFake) Create(_ context.Context, request *model.RefundRequest) error {
	if request.ID.IsZero() {
		request.ID = model.NewID()
	}
	copy := *request
	r.items[request.ID] = &copy
	return nil
}

func (r *refundRepositoryFake) FindByID(_ context.Context, id model.ID) (*model.RefundRequest, error) {
	return r.items[id], nil
}

func (r *refundRepositoryFake) FindByOrder(_ context.Context, orderID model.ID) (*model.RefundRequest, error) {
	for _, item := range r.items {
		if item.OrderID == orderID {
			return item, nil
		}
	}
	return nil, nil
}

func (r *refundRepositoryFake) FindByCustomer(_ context.Context, customerID model.ID) ([]model.RefundRequest, error) {
	result := []model.RefundRequest{}
	for _, item := range r.items {
		if item.CustomerID == customerID {
			result = append(result, *item)
		}
	}
	return result, nil
}

func (r *refundRepositoryFake) FindAll(context.Context, string, int, int) ([]model.RefundRequest, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (*refundRepositoryFake) CountByCustomer(context.Context, model.ID, time.Time) (int64, error) {
	return 0, nil
}

func (r *refundRepositoryFake) TransitionStatus(
	_ context.Context,
	id model.ID,
	fromStatuses []string,
	status, resolution string,
) (bool, error) {
	item := r.items[id]
	if item == nil || !containsRefundStatus(fromStatuses, item.Status) {
		return false, nil
	}
	item.Status = status
	item.Resolution = resolution
	item.UpdatedAt = time.Now().UTC()
	return true, nil
}

func (r *refundRepositoryFake) SetProviderState(
	_ context.Context,
	id model.ID,
	_, providerRefundID, providerStatus, failureReason string,
	requestedAt time.Time,
) (bool, error) {
	item := r.items[id]
	if item == nil || item.Status != model.RefundStatusApprovedPendingProvider ||
		(item.ProviderRefundID != "" && item.ProviderRefundID != providerRefundID) {
		return false, nil
	}
	item.ProviderRefundID = providerRefundID
	item.ProviderStatus = providerStatus
	item.ProviderFailureReason = failureReason
	item.ProviderRequestedAt = &requestedAt
	item.UpdatedAt = requestedAt
	return true, nil
}

func (r *refundRepositoryFake) TransitionProviderStatus(
	_ context.Context,
	id model.ID,
	fromStatuses []string,
	status, providerStatus, failureReason string,
	completedAt *time.Time,
) (bool, error) {
	item := r.items[id]
	if item == nil || !containsRefundStatus(fromStatuses, item.Status) {
		return false, nil
	}
	item.Status = status
	item.ProviderStatus = providerStatus
	item.ProviderFailureReason = failureReason
	item.CompletedAt = completedAt
	item.NextReconcileAt = nil
	item.ReconcileLeaseUntil = nil
	item.ReconcileWorkerID = ""
	item.LastReconcileError = ""
	item.UpdatedAt = time.Now().UTC()
	return true, nil
}

func (r *refundRepositoryFake) ClaimProviderReconciliation(
	_ context.Context,
	workerID string,
	now time.Time,
	lease time.Duration,
) (*model.RefundRequest, error) {
	for _, item := range r.items {
		if item.Status != model.RefundStatusApprovedPendingProvider ||
			item.ProviderRefundID == "" ||
			(item.NextReconcileAt != nil && item.NextReconcileAt.After(now)) ||
			(item.ReconcileLeaseUntil != nil && item.ReconcileLeaseUntil.After(now)) {
			continue
		}
		item.ReconcileAttempts++
		item.ReconcileWorkerID = workerID
		leaseUntil := now.Add(lease)
		item.ReconcileLeaseUntil = &leaseUntil
		return item, nil
	}
	return nil, nil
}

func (r *refundRepositoryFake) ClaimSubmission(
	_ context.Context, workerID string, now, createdAfter time.Time, _ time.Duration,
) (*model.RefundRequest, error) {
	for _, item := range r.items {
		if item.ByShop && item.Status == model.RefundStatusApprovedPendingProvider && item.ProviderRefundID == "" &&
			item.CreatedAt.After(createdAfter) && (item.NextReconcileAt == nil || !item.NextReconcileAt.After(now)) {
			item.ReconcileAttempts++
			item.ReconcileWorkerID = workerID
			return item, nil
		}
	}
	return nil, nil
}

func (r *refundRepositoryFake) ScheduleProviderReconciliation(
	_ context.Context,
	id model.ID,
	workerID string,
	retryAt time.Time,
	reason string,
) error {
	item := r.items[id]
	if item == nil || item.ReconcileWorkerID != workerID ||
		item.Status != model.RefundStatusApprovedPendingProvider {
		return nil
	}
	item.NextReconcileAt = &retryAt
	item.LastReconcileError = reason
	item.ReconcileLeaseUntil = nil
	item.ReconcileWorkerID = ""
	return nil
}

func (r *refundRepositoryFake) RequestProviderReconciliation(
	_ context.Context,
	id model.ID,
	now time.Time,
) (bool, error) {
	item := r.items[id]
	if item == nil || item.Status != model.RefundStatusApprovedPendingProvider ||
		item.ProviderRefundID == "" ||
		(item.ReconcileLeaseUntil != nil && item.ReconcileLeaseUntil.After(now)) {
		return false, nil
	}
	item.NextReconcileAt = &now
	item.ReconcileLeaseUntil = nil
	item.ReconcileWorkerID = ""
	item.LastReconcileError = ""
	return true, nil
}

func containsRefundStatus(statuses []string, current string) bool {
	for _, status := range statuses {
		if status == current {
			return true
		}
	}
	return false
}

var _ domain.RefundRepository = (*refundRepositoryFake)(nil)

func (r *refundRepositoryFake) PageByCustomer(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) ([]model.RefundRequest, model.PageMeta, error) {
	items, _ := r.FindByCustomer(ctx, customerID)
	return items, model.NewPageMeta(page, int64(len(items))), nil
}
