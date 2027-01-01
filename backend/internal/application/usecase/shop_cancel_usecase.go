package usecase

import (
	"context"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// shopCancelOrders is what cancelling a paid order needs of the orders.
type shopCancelOrders interface {
	FindByID(ctx context.Context, id model.ID) (*model.Order, error)
	FindBySellerAndID(ctx context.Context, sellerID, orderID model.ID) (*model.Order, error)
	CancelPaid(ctx context.Context, sellerID, orderID model.ID, reason string) (bool, error)
}

type auditRecorder interface {
	RecordAudit(ctx context.Context, log *model.AdminAuditLog) error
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
	coupons couponReturner,
	users domain.UserRepository,
	audit auditRecorder,
	notifications domain.NotificationRepository,
) *ShopCancelUsecase {
	return &ShopCancelUsecase{
		orders: orders, refunds: refunds, stock: returns.restock, coupons: coupons,
		users: users, audit: audit, notifications: notifications,
	}
}

// Cancel cancels the order for one of the shop's reasons. Repeating it for an
// order the shop cancelled already changes nothing.
func (u *ShopCancelUsecase) Cancel(ctx context.Context, actor model.AdminActor, orderID model.ID, reason string) error {
	if !model.ValidShopCancelReason(reason) {
		return domain.ErrInvalidCancelReason
	}
	order, err := u.orders.FindBySellerAndID(ctx, actor.ID, orderID)
	if err != nil {
		return err
	}
	if order == nil {
		return domain.ErrNotFound
	}
	if model.ValidShopCancelReason(order.CancelReason) {
		return nil
	}
	seller, err := u.users.FindByID(ctx, actor.ID)
	if err != nil {
		return err
	}
	if seller == nil {
		return domain.ErrNotFound
	}
	return u.stock.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		cancelled, err := u.orders.CancelPaid(txCtx, actor.ID, orderID, reason)
		if err != nil {
			return fmt.Errorf("cancel paid order: %w", err)
		}
		if !cancelled {
			return domain.ErrOrderCancelClosed
		}
		if err := u.giveBack(txCtx, order); err != nil {
			return err
		}
		refund, err := u.refunds.createForShop(txCtx, order)
		if err != nil {
			return err
		}
		if err := u.audit.RecordAudit(txCtx, &model.AdminAuditLog{
			ActorID: actor.ID, ActorEmail: seller.Email, RequestID: actor.RequestID, TraceID: actor.TraceID,
			Action: "order.cancelled_by_shop", TargetType: "order", TargetID: orderID,
			Metadata: map[string]string{
				"reason": reason, "refund_request_id": refund.ID.Hex(),
				"amount_satang": fmt.Sprint(refund.AmountSatang),
			},
		}); err != nil {
			return fmt.Errorf("record audit: %w", err)
		}
		return u.notifications.CreateMany(txCtx, []model.AppNotification{{
			UserID: order.CustomerID, Type: model.NotificationTypeOrderCancelled,
			Title: "The shop cancelled your order",
			Body: fmt.Sprintf("%s cancelled order #%s. You get back everything you paid for it.",
				order.SellerName, orderNumber(orderID)),
			Data: map[string]string{
				"order_id": orderID.Hex(), "order_number": orderNumber(orderID),
				"shop": order.SellerName, "reason": reason,
			},
		}})
	})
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
	lines := committedLines(reservations, order.SellerID)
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
