package usecase

import (
	"context"
	"fmt"
	"slices"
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
	CreateForReturn(
		ctx context.Context,
		order *model.Order,
		reason string,
		amountSatang, itemsSatang int64,
	) (*model.RefundRequest, error)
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
	photos        privatePhotos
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
	items, partial, err := returnItems(order, req.Items)
	if err != nil {
		return nil, err
	}
	refund := order.TotalSatang
	if partial {
		refund = model.PartialRefundSatang(*order, itemsValue(items))
	}
	request := &model.ReturnRequest{
		OrderID: orderID, CustomerID: customerID, SellerID: order.SellerID,
		ShopName: order.SellerName, CustomerName: order.CustomerName,
		Kind: req.Kind, Reason: req.Reason, Note: req.Note,
		Status: model.ReturnStatusRequested, OrderTotalSatang: order.TotalSatang,
		Items: items, Partial: partial, RefundSatang: refund,
		CreatedAt: now, UpdatedAt: now,
	}
	created, err := u.returns.Create(ctx, request)
	if err != nil {
		return nil, err
	}
	if !created {
		return nil, domain.ErrReturnExists
	}
	what := "an order"
	if partial {
		what = "some items of an order"
	}
	u.notify(ctx, order.SellerID, request, "requested",
		"Return request for an order", fmt.Sprintf("%s asks to return %s (%s).", order.CustomerName, what, req.Kind))
	return request, nil
}

// returnItems turns the customer's choice into returned lines: none, or
// every line in full, is the whole order (partial false). Each choice must
// be a line of the order, once, for 1 up to the units bought.
func returnItems(order *model.Order, chosen []model.ReturnItemRequest) ([]model.ReturnItem, bool, error) {
	whole := make([]model.ReturnItem, 0, len(order.Items))
	for _, line := range order.Items {
		whole = append(whole, returnItem(line, line.Quantity))
	}
	if len(chosen) == 0 {
		return whole, false, nil
	}
	if len(chosen) > len(order.Items) {
		return nil, false, domain.ErrInvalidReturn
	}
	items := make([]model.ReturnItem, 0, len(chosen))
	seen := map[string]bool{}
	units, ordered := 0, 0
	for _, line := range order.Items {
		ordered += line.Quantity
	}
	for _, pick := range chosen {
		key := pick.ProductID + "|" + pick.VariantID
		if seen[key] {
			return nil, false, domain.ErrInvalidReturn
		}
		seen[key] = true
		line, ok := orderLine(order, pick)
		if !ok || pick.Quantity < 1 || pick.Quantity > line.Quantity {
			return nil, false, domain.ErrInvalidReturn
		}
		items = append(items, returnItem(line, pick.Quantity))
		units += pick.Quantity
	}
	if units == ordered {
		return whole, false, nil
	}
	return items, true, nil
}

func orderLine(order *model.Order, pick model.ReturnItemRequest) (model.CartItem, bool) {
	for _, line := range order.Items {
		if line.ProductID.Hex() == pick.ProductID && line.VariantID == pick.VariantID {
			return line, true
		}
	}
	return model.CartItem{}, false
}

func returnItem(line model.CartItem, quantity int) model.ReturnItem {
	return model.ReturnItem{
		ProductID: line.ProductID, VariantID: line.VariantID, Name: line.Name,
		VariantName: line.VariantName, Quantity: quantity, PriceSatang: line.PriceSatang,
		BundleDiscountSatang: model.ShareOf(line.BundleDiscountSatang, int64(quantity), int64(line.Quantity)),
	}
}

// itemsValue is the returned items' value at the prices paid, before vouchers.
func itemsValue(items []model.ReturnItem) int64 {
	var total int64
	for _, item := range items {
		total += item.PriceSatang*int64(item.Quantity) - item.BundleDiscountSatang
	}
	return total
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

// SellerReturns lists the shop's returns: open ones oldest first, or all.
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
	amount, itemsSatang := order.TotalSatang, int64(0)
	if request.Partial {
		amount, itemsSatang = request.RefundSatang, itemsValue(request.Items)
	}
	refund, err := u.refundOpener.CreateForReturn(ctx, order,
		fmt.Sprintf("Return %s (%s) received by the shop.", request.ID.Hex(), request.Reason),
		amount, itemsSatang)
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
	lines := restockLines(request, reservations, sellerID)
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
		return u.restock.putBack(txCtx, lines, "return_restocked", now)
	})
	if err != nil {
		return nil, err
	}
	return u.returns.FindByID(ctx, request.ID)
}

// putBack adds the units of committed reservations to the stock again and
// books it in the inventory ledger.
func (r *returnRestock) putBack(
	ctx context.Context, lines []model.StockReservation, reason string, now time.Time,
) error {
	movements := make([]model.InventoryMovement, 0, len(lines))
	for _, line := range lines {
		if err := r.products.RestoreStock(ctx, line.ProductID, line.VariantID, line.Quantity); err != nil {
			return fmt.Errorf("put product back into stock: %w", err)
		}
		movements = append(movements, model.InventoryMovement{
			ID: model.NewID(), ReservationID: line.ID, CheckoutID: line.CheckoutID,
			SellerID: line.SellerID, ProductID: line.ProductID, ProductName: line.ProductName,
			VariantID: line.VariantID, Quantity: line.Quantity, Delta: line.Quantity,
			Type: model.InventoryMovementRestocked, Reason: reason, CreatedAt: now,
		})
	}
	return r.movements.AppendMany(ctx, movements)
}

// restockLines are the committed reservation lines to put back: all of the
// shop's for a whole-order return, else each returned item's units against
// its reservations.
func restockLines(
	request *model.ReturnRequest,
	reservations []model.StockReservation,
	sellerID model.ID,
) []model.StockReservation {
	committed := committedLines(reservations, sellerID, func(line model.StockReservation) bool {
		return len(request.Items) == 0 || slices.ContainsFunc(request.Items, func(item model.ReturnItem) bool {
			return item.ProductID == line.ProductID && item.VariantID == line.VariantID
		})
	})
	if !request.Partial {
		return committed
	}
	lines := make([]model.StockReservation, 0, len(request.Items))
	for _, item := range request.Items {
		left := item.Quantity
		for _, reservation := range committed {
			if left == 0 {
				break
			}
			if reservation.ProductID != item.ProductID || reservation.VariantID != item.VariantID {
				continue
			}
			line := reservation
			line.Quantity = min(left, reservation.Quantity)
			left -= line.Quantity
			lines = append(lines, line)
		}
	}
	return lines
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

// WithPhotos lets customers show the shop what is wrong.
func (u *ReturnUsecase) WithPhotos(photos privatePhotos) *ReturnUsecase {
	u.photos = photos
	return u
}

// AddPhoto attaches a photo to the customer's return until the shop decides.
// Upload and entry belong together: a photo the return no longer takes is
// deleted again.
func (u *ReturnUsecase) AddPhoto(
	ctx context.Context,
	customerID, returnID model.ID,
	data []byte,
) (*model.ReturnRequest, error) {
	request, err := u.customerReturn(ctx, customerID, returnID)
	if err != nil {
		return nil, err
	}
	if u.photos == nil || request.Status != model.ReturnStatusRequested {
		return nil, domain.ErrReturnStateChanged
	}
	if len(request.Photos) >= model.ReturnMaxPhotos {
		return nil, domain.ErrReturnPhotosFull
	}
	photo, err := u.photos.UploadPrivatePhoto(ctx, model.ImagePurposeReturn, data)
	if err != nil {
		return nil, err
	}
	added, err := u.returns.AddPhoto(ctx, returnID, *photo)
	if err == nil && added {
		return u.returns.FindByID(ctx, returnID)
	}
	u.photos.DeletePrivatePhotos(context.WithoutCancel(ctx), []string{photo.URL})
	if err != nil {
		return nil, err
	}
	return nil, domain.ErrReturnStateChanged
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

// committedLines are the sold lines of a checkout that belong to one of the
// shop's orders: a checkout has two of the same shop once one was split.
func committedLines(
	reservations []model.StockReservation, sellerID model.ID, ordered func(model.StockReservation) bool,
) []model.StockReservation {
	committed := make([]model.StockReservation, 0, len(reservations))
	for _, reservation := range reservations {
		if reservation.SellerID == sellerID && reservation.Status == model.StockReservationCommitted && ordered(reservation) {
			committed = append(committed, reservation)
		}
	}
	return committed
}
