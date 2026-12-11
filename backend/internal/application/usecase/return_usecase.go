package usecase

import (
	"context"
	"fmt"
	"strings"
	"time"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// returnOrders is what returns need from orders.
type returnOrders interface {
	FindByCustomerAndID(ctx context.Context, customerID, orderID model.ID) (*model.Order, error)
	FindBySellerAndID(ctx context.Context, sellerID, orderID model.ID) (*model.Order, error)
}

// returnRefunds opens the refund request a received refund return ends in.
type returnRefunds interface {
	CreateForReturn(ctx context.Context, order *model.Order, reason string) (*model.RefundRequest, error)
}

// ReturnUsecase runs returns and exchanges of delivered orders: the customer
// asks, the shop approves or rejects, the customer ships the order back, and
// the shop confirms it arrived. A refund return then opens the order's
// refund request (admins approve it as usual); an exchange ends when the
// shop ships the replacement. Every step is conditional on the status read,
// so two actions cannot both apply.
type ReturnUsecase struct {
	returns       domain.ReturnRepository
	orders        returnOrders
	refunds       domain.RefundRepository
	refundOpener  returnRefunds
	users         domain.UserRepository
	notifications domain.NotificationRepository
	now           func() time.Time
	restock       *returnRestock
}

// returnRestock holds what putting a refund return back into stock needs.
type returnRestock struct {
	tx           domain.TransactionManager
	checkouts    domain.CheckoutStatusRepository
	reservations domain.StockReservationReader
	products     interface {
		RestoreStock(ctx context.Context, id model.ID, variantID string, quantity int) error
	}
	movements domain.InventoryMovementRepository
}

// WithRestock lets shops put received refund returns back into stock.
func (u *ReturnUsecase) WithRestock(
	tx domain.TransactionManager,
	checkouts domain.CheckoutStatusRepository,
	reservations domain.StockReservationReader,
	products interface {
		RestoreStock(ctx context.Context, id model.ID, variantID string, quantity int) error
	},
	movements domain.InventoryMovementRepository,
) *ReturnUsecase {
	u.restock = &returnRestock{
		tx: tx, checkouts: checkouts, reservations: reservations, products: products, movements: movements,
	}
	return u
}

func NewReturnUsecase(
	returns domain.ReturnRepository,
	orders returnOrders,
	refunds domain.RefundRepository,
	refundOpener returnRefunds,
	users domain.UserRepository,
	notifications domain.NotificationRepository,
) *ReturnUsecase {
	return &ReturnUsecase{
		returns: returns, orders: orders, refunds: refunds, refundOpener: refundOpener,
		users: users, notifications: notifications,
		now: func() time.Time { return time.Now().UTC() },
	}
}

// Request asks to return the customer's delivered order. It must be paid,
// delivered within model.ReturnWindow, without a refund request, and have
// no return yet.
func (u *ReturnUsecase) Request(
	ctx context.Context,
	customerID, orderID model.ID,
	req model.ReturnRequestCreate,
) (*model.ReturnRequest, error) {
	req.Note = strings.TrimSpace(req.Note)
	if !req.Valid() {
		return nil, domain.ErrInvalidReturn
	}
	order, err := u.orders.FindByCustomerAndID(ctx, customerID, orderID)
	if err != nil {
		return nil, err
	}
	if order == nil {
		return nil, domain.ErrNotFound
	}
	now := u.now()
	if order.Status != model.OrderStatusDelivered || order.DeliveredAt == nil ||
		now.Sub(order.DeliveredAt.UTC()) > model.ReturnWindow ||
		order.PaymentStatus != model.PaymentStatusPaid {
		return nil, domain.ErrReturnIneligible
	}
	if refund, err := u.refunds.FindByOrder(ctx, orderID); err != nil {
		return nil, err
	} else if refund != nil {
		return nil, domain.ErrReturnIneligible
	}
	request := &model.ReturnRequest{
		OrderID: orderID, CustomerID: customerID, SellerID: order.SellerID,
		ShopName: order.SellerName, CustomerName: order.CustomerName,
		Kind: req.Kind, Reason: req.Reason, Note: req.Note,
		Status: model.ReturnStatusRequested, OrderTotalSatang: order.TotalSatang,
		CreatedAt: now, UpdatedAt: now,
	}
	created, err := u.returns.Create(ctx, request)
	if err != nil {
		return nil, err
	}
	if !created {
		return nil, domain.ErrReturnExists
	}
	u.notify(ctx, order.SellerID, request, "requested",
		"Return request for an order", fmt.Sprintf("%s asks to return an order (%s).", order.CustomerName, req.Kind))
	return request, nil
}

// CustomerReturns lists the customer's returns, newest first.
func (u *ReturnUsecase) CustomerReturns(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) (*model.ReturnRequestPage, error) {
	items, meta, err := u.returns.PageByCustomer(ctx, customerID, page)
	if err != nil {
		return nil, err
	}
	return &model.ReturnRequestPage{Items: items, Meta: meta}, nil
}

// SellerReturns lists the shop's returns: open ones oldest first, or all.
// AdminReturns lists every shop's returns; filter is open (the default),
// closed or all.
func (u *ReturnUsecase) AdminReturns(
	ctx context.Context,
	filter string,
	page model.PageRequest,
) (*model.ReturnRequestPage, error) {
	if filter == "" {
		filter = model.ReturnFilterOpen
	}
	switch filter {
	case model.ReturnFilterOpen, model.ReturnFilterClosed, model.ReturnFilterAll:
	default:
		return nil, domain.ErrInvalidAdminQuery
	}
	items, meta, err := u.returns.PageForAdmin(ctx, filter, page)
	if err != nil {
		return nil, err
	}
	return &model.ReturnRequestPage{Items: items, Meta: meta}, nil
}

func (u *ReturnUsecase) SellerReturns(
	ctx context.Context,
	sellerID model.ID,
	open bool,
	page model.PageRequest,
) (*model.ReturnRequestPage, error) {
	items, meta, err := u.returns.PageBySeller(ctx, sellerID, open, page)
	if err != nil {
		return nil, err
	}
	return &model.ReturnRequestPage{Items: items, Meta: meta}, nil
}

// Cancel withdraws the customer's request before the shop decided.
func (u *ReturnUsecase) Cancel(ctx context.Context, customerID, returnID model.ID) (*model.ReturnRequest, error) {
	request, err := u.customerReturn(ctx, customerID, returnID)
	if err != nil {
		return nil, err
	}
	return u.move(ctx, request, model.ReturnStatusRequested, model.ReturnStatusCancelled,
		map[string]any{"resolved_at": u.now()})
}

// ShipBack records the customer's return parcel for an approved return.
func (u *ReturnUsecase) ShipBack(
	ctx context.Context,
	customerID, returnID model.ID,
	parcel model.ReturnTrackingUpdate,
) (*model.ReturnRequest, error) {
	if !parcel.Valid() {
		return nil, domain.ErrInvalidReturn
	}
	request, err := u.customerReturn(ctx, customerID, returnID)
	if err != nil {
		return nil, err
	}
	updated, err := u.move(ctx, request, model.ReturnStatusApproved, model.ReturnStatusShippedBack, map[string]any{
		"return_carrier": strings.TrimSpace(parcel.Carrier), "return_tracking": strings.TrimSpace(parcel.Tracking),
	})
	if err == nil {
		u.notify(ctx, request.SellerID, updated, "shipped_back",
			"A return is on its way back", "The customer shipped the order back with "+updated.ReturnCarrier+".")
	}
	return updated, err
}

// Approve accepts a request; note holds the return instructions.
func (u *ReturnUsecase) Approve(
	ctx context.Context,
	sellerID, returnID model.ID,
	decision model.ReturnDecision,
) (*model.ReturnRequest, error) {
	note := strings.TrimSpace(decision.Note)
	if utf8.RuneCountInString(note) > model.ReturnSellerNoteMaxLength {
		return nil, domain.ErrInvalidReturn
	}
	request, err := u.sellerReturn(ctx, sellerID, returnID)
	if err != nil {
		return nil, err
	}
	updated, err := u.move(ctx, request, model.ReturnStatusRequested, model.ReturnStatusApproved,
		map[string]any{"seller_note": note})
	if err == nil {
		u.notify(ctx, request.CustomerID, updated, "approved",
			"Your return was approved", "Send the order back to "+request.ShopName+" and add the tracking number.")
	}
	return updated, err
}

// Reject declines a request with a reason the customer sees.
func (u *ReturnUsecase) Reject(
	ctx context.Context,
	sellerID, returnID model.ID,
	decision model.ReturnDecision,
) (*model.ReturnRequest, error) {
	note := strings.TrimSpace(decision.Note)
	length := utf8.RuneCountInString(note)
	if length < model.ReturnOtherNoteMinLength || length > model.ReturnSellerNoteMaxLength {
		return nil, domain.ErrInvalidReturn
	}
	request, err := u.sellerReturn(ctx, sellerID, returnID)
	if err != nil {
		return nil, err
	}
	updated, err := u.move(ctx, request, model.ReturnStatusRequested, model.ReturnStatusRejected,
		map[string]any{"seller_note": note, "resolved_at": u.now()})
	if err == nil {
		u.notify(ctx, request.CustomerID, updated, "rejected",
			"Your return was declined", request.ShopName+": "+note)
	}
	return updated, err
}

// Receive confirms the shop got the order back. A refund return then opens
// the order's refund request and is done; an exchange waits for the
// replacement.
func (u *ReturnUsecase) Receive(ctx context.Context, sellerID, returnID model.ID) (*model.ReturnRequest, error) {
	request, err := u.sellerReturn(ctx, sellerID, returnID)
	if err != nil {
		return nil, err
	}
	if request.Kind == model.ReturnKindExchange {
		updated, err := u.move(ctx, request, model.ReturnStatusShippedBack, model.ReturnStatusReceived, nil)
		if err == nil {
			u.notify(ctx, request.CustomerID, updated, "received",
				"Your return arrived", request.ShopName+" received the order and will send the replacement.")
		}
		return updated, err
	}
	if request.Status != model.ReturnStatusShippedBack {
		return nil, domain.ErrReturnStateChanged
	}
	order, err := u.orders.FindBySellerAndID(ctx, sellerID, request.OrderID)
	if err != nil {
		return nil, err
	}
	if order == nil {
		return nil, domain.ErrNotFound
	}
	refund, err := u.refundOpener.CreateForReturn(ctx, order,
		fmt.Sprintf("Return %s (%s) received by the shop.", request.ID.Hex(), request.Reason))
	if err != nil {
		return nil, err
	}
	updated, err := u.move(ctx, request, model.ReturnStatusShippedBack, model.ReturnStatusRefundRequested,
		map[string]any{"refund_request_id": refund.ID, "resolved_at": u.now()})
	if err == nil {
		u.notify(ctx, request.CustomerID, updated, "refund_requested",
			"Your return arrived", request.ShopName+" received the order; your refund is being reviewed.")
	}
	return updated, err
}

// Restock puts a received refund return's items back into stock: each of
// the order's committed reservation lines is restored and booked in the
// inventory ledger as restocked, in one transaction, at most once. An
// exchange is never restocked: the returned item stands in for the
// replacement.
func (u *ReturnUsecase) Restock(ctx context.Context, sellerID, returnID model.ID) (*model.ReturnRequest, error) {
	request, err := u.sellerReturn(ctx, sellerID, returnID)
	if err != nil {
		return nil, err
	}
	if request.RestockedAt != nil {
		return nil, domain.ErrAlreadyRestocked
	}
	if u.restock == nil || request.Kind != model.ReturnKindRefund ||
		request.Status != model.ReturnStatusRefundRequested {
		return nil, domain.ErrRestockUnavailable
	}
	checkout, err := u.restock.checkouts.FindByOrder(ctx, request.CustomerID, request.OrderID)
	if err != nil {
		return nil, err
	}
	if checkout == nil {
		return nil, domain.ErrRestockUnavailable
	}
	reservations, err := u.restock.reservations.FindByCheckout(ctx, checkout.ID)
	if err != nil {
		return nil, err
	}
	lines := make([]model.StockReservation, 0, len(reservations))
	for _, reservation := range reservations {
		if reservation.SellerID == sellerID && reservation.Status == model.StockReservationCommitted {
			lines = append(lines, reservation)
		}
	}
	if len(lines) == 0 {
		return nil, domain.ErrRestockUnavailable
	}
	now := u.now()
	err = u.restock.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		marked, err := u.returns.MarkRestocked(txCtx, request.ID, now)
		if err != nil {
			return err
		}
		if !marked {
			return domain.ErrAlreadyRestocked
		}
		movements := make([]model.InventoryMovement, 0, len(lines))
		for _, line := range lines {
			if err := u.restock.products.RestoreStock(txCtx, line.ProductID, line.VariantID, line.Quantity); err != nil {
				return fmt.Errorf("restock returned product: %w", err)
			}
			movements = append(movements, model.InventoryMovement{
				ID: model.NewID(), ReservationID: line.ID, CheckoutID: line.CheckoutID,
				SellerID: line.SellerID, ProductID: line.ProductID, ProductName: line.ProductName,
				VariantID: line.VariantID, Quantity: line.Quantity, Delta: line.Quantity,
				Type: model.InventoryMovementRestocked, Reason: "return_restocked", CreatedAt: now,
			})
		}
		return u.restock.movements.AppendMany(txCtx, movements)
	})
	if err != nil {
		return nil, err
	}
	return u.returns.FindByID(ctx, request.ID)
}

// ShipReplacement records the replacement parcel, which ends an exchange.
func (u *ReturnUsecase) ShipReplacement(
	ctx context.Context,
	sellerID, returnID model.ID,
	parcel model.ReturnTrackingUpdate,
) (*model.ReturnRequest, error) {
	if !parcel.Valid() {
		return nil, domain.ErrInvalidReturn
	}
	request, err := u.sellerReturn(ctx, sellerID, returnID)
	if err != nil {
		return nil, err
	}
	if request.Kind != model.ReturnKindExchange {
		return nil, domain.ErrReturnStateChanged
	}
	updated, err := u.move(ctx, request, model.ReturnStatusReceived, model.ReturnStatusReplacementShipped,
		map[string]any{
			"replacement_carrier":  strings.TrimSpace(parcel.Carrier),
			"replacement_tracking": strings.TrimSpace(parcel.Tracking),
			"resolved_at":          u.now(),
		})
	if err == nil {
		u.notify(ctx, request.CustomerID, updated, "replacement_shipped",
			"Your replacement is on its way", request.ShopName+" shipped it with "+updated.ReplacementCarrier+".")
	}
	return updated, err
}

func (u *ReturnUsecase) customerReturn(ctx context.Context, customerID, returnID model.ID) (*model.ReturnRequest, error) {
	request, err := u.returns.FindByID(ctx, returnID)
	if err != nil {
		return nil, err
	}
	if request == nil || request.CustomerID != customerID {
		return nil, domain.ErrNotFound
	}
	return request, nil
}

func (u *ReturnUsecase) sellerReturn(ctx context.Context, sellerID, returnID model.ID) (*model.ReturnRequest, error) {
	request, err := u.returns.FindByID(ctx, returnID)
	if err != nil {
		return nil, err
	}
	if request == nil || request.SellerID != sellerID {
		return nil, domain.ErrNotFound
	}
	return request, nil
}

// move applies a transition and returns the stored result; a return no
// longer in from is ErrReturnStateChanged.
func (u *ReturnUsecase) move(
	ctx context.Context,
	request *model.ReturnRequest,
	from, to string,
	set map[string]any,
) (*model.ReturnRequest, error) {
	if request.Status != from {
		return nil, domain.ErrReturnStateChanged
	}
	moved, err := u.returns.Transition(ctx, request.ID, from, to, set)
	if err != nil {
		return nil, err
	}
	if !moved {
		return nil, domain.ErrReturnStateChanged
	}
	return u.returns.FindByID(ctx, request.ID)
}

// notify is best effort: the return moved either way. data.event lets the
// app word the notice in the user's language.
func (u *ReturnUsecase) notify(
	ctx context.Context,
	userID model.ID,
	request *model.ReturnRequest,
	event, title, body string,
) {
	if u.notifications == nil || request == nil {
		return
	}
	_ = u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: userID, Type: model.NotificationTypeReturn, Title: title, Body: body,
		Data: map[string]string{
			"return_id": request.ID.Hex(), "order_id": request.OrderID.Hex(),
			model.ReturnNotificationEventData: event, "kind": request.Kind,
		},
	}})
}
