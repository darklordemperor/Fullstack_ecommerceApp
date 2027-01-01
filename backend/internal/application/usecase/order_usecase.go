package usecase

import (
	"context"
	"errors"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

var ErrInvalidOrderTransition = errors.New("invalid order status transition")

type OrderUsecase struct {
	orders         domain.OrderRepository
	checkouts      domain.CheckoutStatusRepository
	reservations   domain.StockReservationReader
	notifications  domain.NotificationRepository
	sales          saleRecorder
	parcelCarriers []string
	customers      domain.UserRepository
	tx             domain.TransactionManager
}

type saleRecorder interface {
	RecordSale(ctx context.Context, order model.Order) error
}

// WithAddressBook lets customers send an order to another of their addresses.
func (u *OrderUsecase) WithAddressBook(customers domain.UserRepository) *OrderUsecase {
	u.customers = customers
	return u
}

// WithPayouts books each delivered order in the seller ledger, inside the
// delivery transaction.
func (u *OrderUsecase) WithPayouts(sales saleRecorder) *OrderUsecase {
	u.sales = sales
	return u
}

func (u *OrderUsecase) WithCheckoutStatus(
	checkouts domain.CheckoutStatusRepository,
	reservations domain.StockReservationReader,
) *OrderUsecase {
	u.checkouts = checkouts
	u.reservations = reservations
	return u
}

func NewOrderUsecase(
	orders domain.OrderRepository,
	notifications domain.NotificationRepository,
	tx domain.TransactionManager,
) *OrderUsecase {
	return &OrderUsecase{orders: orders, notifications: notifications, tx: tx}
}

func (u *OrderUsecase) CustomerOrders(
	ctx context.Context,
	customerID model.ID,
	query model.OrderListQuery,
) ([]model.Order, model.PageMeta, error) {
	return u.orders.PageByCustomer(ctx, customerID, query)
}

func (u *OrderUsecase) CustomerOrder(
	ctx context.Context,
	customerID, orderID model.ID,
) (*model.Order, error) {
	order, err := u.orders.FindByCustomerAndID(ctx, customerID, orderID)
	if err != nil {
		return nil, err
	}
	if order == nil {
		return nil, domain.ErrNotFound
	}
	return order, nil
}

func (u *OrderUsecase) CustomerCheckoutStatus(
	ctx context.Context,
	customerID, orderID model.ID,
) (*model.CheckoutInventoryStatus, error) {
	if u.checkouts == nil || u.reservations == nil {
		return nil, domain.ErrNotFound
	}
	checkout, err := u.checkouts.FindByOrder(ctx, customerID, orderID)
	if err != nil {
		return nil, err
	}
	if checkout == nil {
		return nil, domain.ErrNotFound
	}
	reservations, err := u.reservations.FindByCheckout(ctx, checkout.ID)
	if err != nil {
		return nil, err
	}
	lines := make([]model.CheckoutReservationLine, 0, len(reservations))
	for _, reservation := range reservations {
		lines = append(lines, model.CheckoutReservationLine{
			ProductID:   reservation.ProductID,
			ProductName: reservation.ProductName,
			VariantID:   reservation.VariantID,
			Quantity:    reservation.Quantity,
			Status:      reservation.Status,
			Reason:      reservation.Reason,
		})
	}
	return &model.CheckoutInventoryStatus{
		CheckoutID:        checkout.ID,
		OrderID:           orderID,
		OrderIDs:          checkout.OrderIDs,
		PaymentStatus:     checkout.PaymentStatus,
		PaymentProvider:   checkout.PaymentProvider,
		ReservationStatus: aggregateReservationStatus(reservations),
		ExpiresAt:         checkout.ExpiresAt,
		UpdatedAt:         checkout.UpdatedAt,
		Reservations:      lines,
	}, nil
}

func aggregateReservationStatus(reservations []model.StockReservation) string {
	if len(reservations) == 0 {
		return model.StockReservationUnavailable
	}
	status := reservations[0].Status
	for _, reservation := range reservations[1:] {
		if reservation.Status != status {
			return model.StockReservationMixed
		}
	}
	return status
}

// WithParcelCarriers names the carriers whose parcels are followed
// automatically. Orders keep these spellings, whatever the seller typed.
func (u *OrderUsecase) WithParcelCarriers(carriers []string) *OrderUsecase {
	u.parcelCarriers = carriers
	return u
}

// ParcelCarriers returns the carriers whose parcels are followed automatically.
func (u *OrderUsecase) ParcelCarriers() []string {
	return append([]string{}, u.parcelCarriers...)
}

func (u *OrderUsecase) UpdateFulfillment(
	ctx context.Context,
	sellerID, orderID model.ID,
	req model.FulfillmentRequest,
) error {
	req.Status = strings.TrimSpace(req.Status)
	req.TrackingCarrier = strings.TrimSpace(req.TrackingCarrier)
	req.TrackingNumber = strings.TrimSpace(req.TrackingNumber)
	for _, carrier := range u.parcelCarriers {
		if strings.EqualFold(carrier, req.TrackingCarrier) {
			req.TrackingCarrier = carrier
		}
	}
	fromStatus := ""
	switch req.Status {
	case model.OrderStatusProcessing:
		fromStatus = model.OrderStatusPaid
	case model.OrderStatusShipped:
		fromStatus = model.OrderStatusProcessing
		if req.TrackingCarrier == "" || req.TrackingNumber == "" {
			return ErrInvalidOrderTransition
		}
	case model.OrderStatusDelivered:
		fromStatus = model.OrderStatusShipped
	default:
		return ErrInvalidOrderTransition
	}
	order, err := u.orders.FindBySellerAndID(ctx, sellerID, orderID)
	if err != nil {
		return err
	}
	if order == nil {
		return domain.ErrNotFound
	}
	updated := false
	err = u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		var updateErr error
		updated, updateErr = u.orders.UpdateFulfillment(
			txCtx, orderID, sellerID, fromStatus, req.Status,
			req.TrackingCarrier, req.TrackingNumber,
		)
		if updateErr != nil || !updated {
			return updateErr
		}
		if req.Status == model.OrderStatusDelivered {
			if err := u.recordDelivery(txCtx, *order); err != nil {
				return err
			}
		}
		if u.notifications == nil {
			return nil
		}
		body := "Your order status changed to " + req.Status + "."
		data := map[string]string{"order_id": order.ID.Hex(), "status": req.Status}
		if req.Status == model.OrderStatusShipped {
			body = "Your order shipped with " + req.TrackingCarrier + "."
			data["tracking_carrier"] = req.TrackingCarrier
			data["tracking_number"] = req.TrackingNumber
		}
		return u.notifications.CreateMany(txCtx, []model.AppNotification{{
			UserID: order.CustomerID, Type: model.NotificationTypeShipment,
			Title: "Order updated", Body: body, Data: data,
		}})
	})
	if err != nil {
		return err
	}
	if !updated {
		return ErrInvalidOrderTransition
	}
	return nil
}

// recordDelivery books the shop's sale; the days for returns, the payout's
// hold and the customer's points count from now.
func (u *OrderUsecase) recordDelivery(ctx context.Context, order model.Order) error {
	if u.sales == nil {
		return nil
	}
	deliveredAt := time.Now().UTC()
	order.Status, order.DeliveredAt = model.OrderStatusDelivered, &deliveredAt
	return u.sales.RecordSale(ctx, order)
}

// ConfirmReceived lets the customer say that a shipped order arrived. It is
// delivered then, as if the shop or the carrier had said so, and the shop is
// told. An order that is delivered already stays as it is, so asking twice
// does no harm.
func (u *OrderUsecase) ConfirmReceived(ctx context.Context, customerID, orderID model.ID) error {
	order, err := u.CustomerOrder(ctx, customerID, orderID)
	if err != nil {
		return err
	}
	switch order.Status {
	case model.OrderStatusDelivered:
		return nil
	case model.OrderStatusShipped:
	default:
		return domain.ErrOrderNotShipped
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		updated, err := u.orders.UpdateFulfillment(
			txCtx, orderID, order.SellerID, model.OrderStatusShipped, model.OrderStatusDelivered, "", "",
		)
		// Not updated: the shop or the carrier was faster.
		if err != nil || !updated {
			return err
		}
		if err := u.recordDelivery(txCtx, *order); err != nil {
			return err
		}
		if u.notifications == nil {
			return nil
		}
		return u.notifications.CreateMany(txCtx, []model.AppNotification{{
			UserID: order.SellerID, Type: model.NotificationTypeOrderReceived,
			Title: "Order received",
			Body:  "The customer confirmed that order #" + orderNumber(order.ID) + " arrived.",
			Data:  map[string]string{"order_id": order.ID.Hex(), "order_number": orderNumber(order.ID)},
		}})
	})
}

// ChangeAddress sends an order to another entry of the customer's address book,
// until the shop starts packing it. The delivery fee stays, since it does not
// depend on the address. A shop that was already paid is told, without the
// address: its push message shows on a locked phone.
func (u *OrderUsecase) ChangeAddress(ctx context.Context, customerID, orderID, addressID model.ID) error {
	order, err := u.CustomerOrder(ctx, customerID, orderID)
	if err != nil {
		return err
	}
	customer, err := u.customers.FindByID(ctx, customerID)
	if err != nil {
		return err
	}
	if customer == nil {
		return domain.ErrNotFound
	}
	address, err := ShippingAddressFor(customer, addressID)
	if err != nil {
		return err
	}
	if order.ShippingAddress != nil && *order.ShippingAddress == address {
		return nil
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		changed, err := u.orders.ChangeAddress(txCtx, orderID, customerID, order.Status, address)
		if err != nil {
			return err
		}
		if !changed {
			return domain.ErrAddressChangeClosed
		}
		if u.notifications == nil || order.Status != model.OrderStatusPaid {
			return nil
		}
		return u.notifications.CreateMany(txCtx, []model.AppNotification{{
			UserID: order.SellerID, Type: model.NotificationTypeAddressChanged,
			Title: "Delivery address changed",
			Body:  "The customer changed the address of order #" + orderNumber(order.ID) + ". Check it before you pack.",
			Data:  map[string]string{"order_id": order.ID.Hex(), "order_number": orderNumber(order.ID)},
		}})
	})
}

// orderNumber is the short number the apps show for an order.
func orderNumber(id model.ID) string {
	text := id.Hex()
	return text[len(text)-8:]
}
