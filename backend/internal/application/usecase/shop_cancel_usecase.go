package usecase

import (
	"context"
	"fmt"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// shopCancelOrders is what cancelling a paid order needs of the orders.
type shopCancelOrders interface {
	FindByID(ctx context.Context, id model.ID) (*model.Order, error)
	FindBySellerAndID(ctx context.Context, sellerID, orderID model.ID) (*model.Order, error)
	CancelPaid(ctx context.Context, sellerID, orderID model.ID, reason string) (bool, error)
	SplitPaid(ctx context.Context, rest, split *model.Order) (bool, error)
	FindSplits(ctx context.Context, customerID, orderID model.ID) ([]model.Order, error)
}

type auditRecorder interface {
	RecordAudit(ctx context.Context, log *model.AdminAuditLog) error
}

type checkoutOrderAdder interface {
	AddOrder(ctx context.Context, customerID, orderID, added model.ID) error
}

type couponReturner interface {
	GiveBack(ctx context.Context, checkoutKey string, couponID, orderID model.ID, orders int) error
}

// ShopCancelUsecase lets a shop cancel a paid order it has not shipped. One
// transaction cancels it, puts the units back into stock, gives coupons back,
// opens the full refund, writes the audit log and tells the customer. Points
// follow when the refund completes, and the shop earned nothing yet.
type ShopCancelUsecase struct {
	orders        shopCancelOrders
	refunds       *RefundUsecase
	stock         *returnRestock
	checkouts     checkoutOrderAdder
	coupons       couponReturner
	users         domain.UserRepository
	audit         auditRecorder
	notifications domain.NotificationRepository
}

// NewShopCancelUsecase puts stock back the way returns does.
func NewShopCancelUsecase(
	orders shopCancelOrders,
	refunds *RefundUsecase,
	returns *ReturnUsecase,
	checkouts checkoutOrderAdder,
	coupons couponReturner,
	users domain.UserRepository,
	audit auditRecorder,
	notifications domain.NotificationRepository,
) *ShopCancelUsecase {
	return &ShopCancelUsecase{
		orders: orders, refunds: refunds, stock: returns.restock, checkouts: checkouts, coupons: coupons,
		users: users, audit: audit, notifications: notifications,
	}
}

// Cancel cancels the order for one of the shop's reasons, or only some of its
// lines: those become an order of their own first, and the rest still ships.
// It returns the order that is cancelled. Repeating it changes nothing.
func (u *ShopCancelUsecase) Cancel(
	ctx context.Context, actor model.AdminActor, orderID model.ID, reason string, lines []model.OrderLineRef,
) (model.ID, error) {
	if !model.ValidShopCancelReason(reason) {
		return "", domain.ErrInvalidCancelReason
	}
	seller, err := u.users.FindByID(ctx, actor.ID)
	if err != nil {
		return "", err
	}
	if seller == nil {
		return "", domain.ErrNotFound
	}
	var cancelled model.ID
	err = u.stock.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		order, err := u.orders.FindBySellerAndID(txCtx, actor.ID, orderID)
		if err != nil {
			return err
		}
		if order == nil {
			return domain.ErrNotFound
		}
		cancelled = order.ID
		if model.ValidShopCancelReason(order.CancelReason) {
			return nil
		}
		if len(lines) > 0 {
			split, done, err := u.split(txCtx, order, lines)
			if err != nil {
				return err
			}
			cancelled = split.ID
			if done {
				return nil
			}
			order = split
		}
		return u.cancel(txCtx, actor, seller.Email, order, reason)
	})
	return cancelled, err
}

// split makes the lines an order of their own, unless they are all of the
// order. done is true when they were cancelled before.
func (u *ShopCancelUsecase) split(
	ctx context.Context, order *model.Order, lines []model.OrderLineRef,
) (split *model.Order, done bool, err error) {
	left, unknown := len(order.Items), len(lines)
	for _, item := range order.Items {
		if slices.ContainsFunc(lines, func(line model.OrderLineRef) bool { return line.Names(item) }) {
			left--
		}
	}
	for _, line := range lines {
		if slices.ContainsFunc(order.Items, line.Names) {
			unknown--
		}
	}
	if unknown == len(lines) {
		earlier, err := u.orders.FindSplits(ctx, order.CustomerID, order.ID)
		if err != nil {
			return nil, false, err
		}
		for i := range earlier {
			if !slices.ContainsFunc(lines, func(line model.OrderLineRef) bool {
				return !slices.ContainsFunc(earlier[i].Items, line.Names)
			}) {
				return &earlier[i], true, nil
			}
		}
	}
	if unknown > 0 {
		return nil, false, domain.ErrNotFound
	}
	if left == 0 {
		return order, false, nil
	}
	rest, part, ok := order.SplitLines(lines)
	if !ok {
		return nil, false, domain.ErrRefundIneligible
	}
	stored, err := u.orders.SplitPaid(ctx, &rest, &part)
	if err != nil {
		return nil, false, fmt.Errorf("split order: %w", err)
	}
	if !stored {
		return nil, false, domain.ErrOrderCancelClosed
	}
	if err := u.checkouts.AddOrder(ctx, order.CustomerID, order.ID, part.ID); err != nil {
		return nil, false, fmt.Errorf("add split order to its checkout: %w", err)
	}
	return &part, false, nil
}

func (u *ShopCancelUsecase) cancel(
	ctx context.Context, actor model.AdminActor, sellerEmail string, order *model.Order, reason string,
) error {
	changed, err := u.orders.CancelPaid(ctx, actor.ID, order.ID, reason)
	if err != nil {
		return fmt.Errorf("cancel paid order: %w", err)
	}
	if !changed {
		return domain.ErrOrderCancelClosed
	}
	if err := u.giveBack(ctx, order); err != nil {
		return err
	}
	refund, err := u.refunds.createForShop(ctx, order)
	if err != nil {
		return err
	}
	audited := map[string]string{
		"reason": reason, "refund_request_id": refund.ID.Hex(), "amount_satang": fmt.Sprint(refund.AmountSatang),
	}
	notice := model.AppNotification{
		UserID: order.CustomerID, Type: model.NotificationTypeOrderCancelled,
		Title: "The shop cancelled your order",
		Body: fmt.Sprintf("%s cancelled order #%s. You get back everything you paid for it.",
			order.SellerName, orderNumber(order.ID)),
		Data: map[string]string{
			"order_id": order.ID.Hex(), "order_number": orderNumber(order.ID),
			"shop": order.SellerName, "reason": reason,
		},
	}
	if !order.SplitFrom.IsZero() {
		from := orderNumber(order.SplitFrom)
		audited["split_from"] = order.SplitFrom.Hex()
		notice.Title = "The shop cancelled a part of your order"
		notice.Body = fmt.Sprintf("%s cancelled some products of order #%s. You get back what you paid for them; the rest is still coming.",
			order.SellerName, from)
		notice.Data["split_from_number"] = from
	}
	if err := u.audit.RecordAudit(ctx, &model.AdminAuditLog{
		ActorID: actor.ID, ActorEmail: sellerEmail, RequestID: actor.RequestID, TraceID: actor.TraceID,
		Action: "order.cancelled_by_shop", TargetType: "order", TargetID: order.ID, Metadata: audited,
	}); err != nil {
		return fmt.Errorf("record audit: %w", err)
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{notice})
}

// giveBack returns the order's units to the stock and its coupons to the
// customer. A coupon that also covers other shops' orders of the checkout
// stays used until they are all cancelled.
func (u *ShopCancelUsecase) giveBack(ctx context.Context, order *model.Order) error {
	checkout, err := u.stock.checkouts.FindByOrder(ctx, order.CustomerID, order.ID)
	if err != nil || checkout == nil {
		return err
	}
	reservations, err := u.stock.reservations.FindByCheckout(ctx, checkout.ID)
	if err != nil {
		return err
	}
	lines := committedLines(reservations, order.SellerID, func(line model.StockReservation) bool {
		return slices.ContainsFunc(order.Items, func(item model.CartItem) bool {
			return item.ProductID == line.ProductID && item.VariantID == line.VariantID
		})
	})
	if len(lines) > 0 {
		if err := u.stock.putBack(ctx, lines, "shop_cancelled", time.Now().UTC()); err != nil {
			return err
		}
	}
	if len(order.CouponApplications) == 0 {
		return nil
	}
	using := map[model.ID]int{}
	for _, id := range checkout.OrderIDs {
		other, err := u.orders.FindByID(ctx, id)
		if err != nil {
			return err
		}
		if other == nil {
			continue
		}
		for _, coupon := range other.CouponApplications {
			using[coupon.CouponID]++
		}
	}
	for _, coupon := range order.CouponApplications {
		if err := u.coupons.GiveBack(ctx, checkout.Key, coupon.CouponID, order.ID, using[coupon.CouponID]); err != nil {
			return fmt.Errorf("give coupon back: %w", err)
		}
	}
	return nil
}
