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

// Order email delivery tuning.
const (
	orderEmailBatchSize   = 20
	orderEmailTimeout     = 20 * time.Second
	orderEmailLease       = time.Minute
	orderEmailMaxAttempts = 6
	// orderEmailMaxAge skips emails that an outage held back for longer: the
	// order has moved on, and the app shows where it is.
	orderEmailMaxAge = 24 * time.Hour
)

var errOrderEmailNotDelivered = errors.New("order email not delivered after its last attempt")

// OrderEmailDelivery mails customers about their orders: paid, shipped,
// delivered and refunded. It sends the notifications stored in the same
// transaction as the order's change, so an email never announces something
// that did not happen. A crash right after sending can repeat one. Notices of a
// new sign-in take the same way.
type OrderEmailDelivery struct {
	queue       domain.OrderEmailQueue
	users       domain.UserRepository
	orders      domain.OrderRepository
	checkouts   domain.CheckoutRequestRepository
	preferences domain.NotificationPreferenceRepository
	sender      domain.EmailSender
	now         func() time.Time
	work        WorkObserver
}

func NewOrderEmailDelivery(
	queue domain.OrderEmailQueue,
	users domain.UserRepository,
	orders domain.OrderRepository,
	checkouts domain.CheckoutRequestRepository,
	preferences domain.NotificationPreferenceRepository,
	sender domain.EmailSender,
	work WorkObserver,
) *OrderEmailDelivery {
	return &OrderEmailDelivery{
		queue: queue, users: users, orders: orders, checkouts: checkouts,
		preferences: preferences, sender: sender,
		now: func() time.Time { return time.Now().UTC() }, work: work,
	}
}

// DeliverPending mails up to limit waiting notifications and reports how many
// it handled.
func (d *OrderEmailDelivery) DeliverPending(ctx context.Context, limit int) (int, error) {
	for handled := 0; handled < limit; handled++ {
		now := d.now()
		notification, err := d.queue.ClaimOrderEmail(ctx, now, now.Add(orderEmailLease))
		if err != nil {
			return handled, fmt.Errorf("claim order email: %w", err)
		}
		d.work.Polled(WorkerOrderEmail)
		if notification == nil {
			return handled, nil
		}
		if err := d.handle(ctx, notification, now); err != nil {
			return handled + 1, err
		}
	}
	return limit, nil
}

func (d *OrderEmailDelivery) handle(ctx context.Context, notification *model.AppNotification, now time.Time) (err error) {
	ctx, done := d.work.Started(ctx, WorkerOrderEmail)
	outcome := error(nil)
	defer func() { done(errors.Join(err, outcome)) }()

	message, err := d.message(ctx, notification)
	if err != nil {
		return err
	}
	state := model.PushStateSkipped
	if message != nil {
		state = model.PushStateSent
		sendCtx, cancel := context.WithTimeout(ctx, orderEmailTimeout)
		sendErr := d.sender.Send(sendCtx, *message)
		cancel()
		if sendErr != nil {
			slog.WarnContext(ctx, "order email failed", "notification_id", notification.ID.Hex(),
				"attempt", notification.EmailAttempts, "error", sendErr)
			if notification.EmailAttempts < orderEmailMaxAttempts {
				retryAt := now.Add(time.Duration(notification.EmailAttempts) * orderEmailLease)
				if err := d.queue.RetryOrderEmail(ctx, notification.ID, retryAt); err != nil {
					return fmt.Errorf("retry order email: %w", err)
				}
				return nil
			}
			state, outcome = model.PushStateFailed, errOrderEmailNotDelivered
		}
	}
	if err := d.queue.FinishOrderEmail(ctx, notification.ID, state); err != nil {
		return fmt.Errorf("finish order email: %w", err)
	}
	return nil
}

// message is nil when the customer should get no email: it is off or too late,
// the account is gone, or nobody confirmed that the address is theirs.
func (d *OrderEmailDelivery) message(ctx context.Context, notification *model.AppNotification) (*model.EmailMessage, error) {
	event := notification.OrderEmailEvent()
	if !notification.Mailed() || d.now().Sub(notification.CreatedAt) > orderEmailMaxAge {
		return nil, nil
	}
	user, err := d.users.FindByID(ctx, notification.UserID)
	if err != nil {
		return nil, fmt.Errorf("read order email customer: %w", err)
	}
	if user == nil || user.DeletedAt != nil || !user.EmailVerified {
		return nil, nil
	}
	if notification.Type == model.NotificationTypeEmailChanged {
		message := emailChangedMessage(notification)
		return &message, nil
	}
	// About the account's safety, so the order email switch does not cover it.
	if notification.Type == model.NotificationTypeNewSignIn {
		message := signInEmailMessage(user.Email, notification)
		return &message, nil
	}
	prefs, err := d.preferences.Get(ctx, notification.UserID)
	if err != nil {
		return nil, fmt.Errorf("read order email preference: %w", err)
	}
	if !prefs.OrderEmails {
		return nil, nil
	}
	ids, err := d.orderIDs(ctx, notification)
	if err != nil {
		return nil, err
	}
	email := model.OrderEmail{Event: event}
	for _, id := range ids {
		order, err := d.orders.FindByCustomerAndID(ctx, notification.UserID, id)
		if err != nil {
			return nil, fmt.Errorf("read mailed order: %w", err)
		}
		if order != nil {
			email.Orders = append(email.Orders, *order)
		}
	}
	if len(email.Orders) == 0 {
		return nil, nil
	}
	message := orderEmailMessage(user.Email, email)
	return &message, nil
}

func (d *OrderEmailDelivery) orderIDs(ctx context.Context, notification *model.AppNotification) ([]model.ID, error) {
	if id, err := model.IDFromHex(notification.Data["order_id"]); err == nil {
		return []model.ID{id}, nil
	}
	id, err := model.IDFromHex(notification.Data["checkout_id"])
	if err != nil {
		return nil, nil
	}
	checkout, err := d.checkouts.FindByID(ctx, id)
	if err != nil {
		return nil, fmt.Errorf("read mailed checkout: %w", err)
	}
	if checkout == nil {
		return nil, nil
	}
	return checkout.OrderIDs, nil
}

// OrderEmailWorker mails waiting order emails every interval.
type OrderEmailWorker struct {
	delivery *OrderEmailDelivery
	interval time.Duration
}

func NewOrderEmailWorker(delivery *OrderEmailDelivery, interval time.Duration) *OrderEmailWorker {
	return &OrderEmailWorker{delivery: delivery, interval: max(interval, time.Second)}
}

func (w *OrderEmailWorker) Run(ctx context.Context) {
	deliverEvery(ctx, "order email", w.interval, orderEmailBatchSize, w.delivery.DeliverPending)
}
