package usecase

import (
	"context"
	"errors"
	"fmt"
	"log/slog"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// PushSettingsUsecase registers a customer's devices for push and keeps the
// categories they want pushed.
type PushSettingsUsecase struct {
	tokens      domain.PushTokenRepository
	preferences domain.NotificationPreferenceRepository
}

func NewPushSettingsUsecase(
	tokens domain.PushTokenRepository,
	preferences domain.NotificationPreferenceRepository,
) *PushSettingsUsecase {
	return &PushSettingsUsecase{tokens: tokens, preferences: preferences}
}

// RegisterDevice stores the device token for the signed-in customer. A token
// already registered to another account moves to this one.
func (u *PushSettingsUsecase) RegisterDevice(ctx context.Context, userID model.ID, req model.PushTokenRequest) error {
	req.Token = strings.TrimSpace(req.Token)
	if !req.Valid() {
		return domain.ErrInvalidPushToken
	}
	return u.tokens.Save(ctx, &model.PushToken{
		UserID: userID, Token: req.Token, Platform: req.Platform, Kind: req.NormalizedKind(),
		SessionID: req.SessionID,
	})
}

// RemoveDevice forgets the device token, as the app does on logout. Removing
// a token the customer does not have is not an error.
func (u *PushSettingsUsecase) RemoveDevice(ctx context.Context, userID model.ID, token string) error {
	token = strings.TrimSpace(token)
	if token == "" || len(token) > model.PushTokenMaxLength {
		return domain.ErrInvalidPushToken
	}
	return u.tokens.Delete(ctx, userID, token)
}

func (u *PushSettingsUsecase) Preferences(ctx context.Context, userID model.ID) (model.NotificationPreferences, error) {
	return u.preferences.Get(ctx, userID)
}

func (u *PushSettingsUsecase) SavePreferences(
	ctx context.Context,
	userID model.ID,
	prefs model.NotificationPreferences,
) (model.NotificationPreferences, error) {
	if err := u.preferences.Save(ctx, userID, prefs); err != nil {
		return model.NotificationPreferences{}, err
	}
	return prefs, nil
}

// Push delivery tuning.
const (
	pushBatchSize   = 50
	pushLease       = 30 * time.Second
	pushMaxAttempts = 5
	// pushMaxAge skips pushes for notifications older than this: after an
	// outage, or once a provider is first configured, a backlog of stale
	// pushes would only be noise. The inbox still has them.
	pushMaxAge = time.Hour
)

// PushDelivery sends stored notifications to the customer's devices. A
// notification is claimed with a lease, so a crashed worker's claim expires
// and another worker retries it.
type PushDelivery struct {
	queue       domain.PushQueue
	tokens      domain.PushTokenRepository
	preferences domain.NotificationPreferenceRepository
	sender      domain.PushSender
	now         func() time.Time
	work        WorkObserver
}

// WithWorkObserver reports each delivery to metrics and traces.
func (d *PushDelivery) WithWorkObserver(observer WorkObserver) *PushDelivery {
	d.work = observer
	return d
}

func NewPushDelivery(
	queue domain.PushQueue,
	tokens domain.PushTokenRepository,
	preferences domain.NotificationPreferenceRepository,
	sender domain.PushSender,
) *PushDelivery {
	return &PushDelivery{
		queue: queue, tokens: tokens, preferences: preferences, sender: sender,
		now: func() time.Time { return time.Now().UTC() }, work: unobserved{},
	}
}

// errPushNotDelivered marks a push given up after its last attempt.
var errPushNotDelivered = errors.New("push not delivered after its last attempt")

// DeliverPending pushes up to limit waiting notifications and reports how
// many it handled.
func (d *PushDelivery) DeliverPending(ctx context.Context, limit int) (int, error) {
	handled := 0
	for handled < limit {
		now := d.now()
		notification, err := d.queue.ClaimPush(ctx, now, now.Add(pushLease))
		if err != nil {
			return handled, fmt.Errorf("claim push: %w", err)
		}
		d.work.Polled(WorkerPushDelivery)
		if notification == nil {
			return handled, nil
		}
		handled++
		if err := d.handle(ctx, notification, now); err != nil {
			return handled, err
		}
	}
	return handled, nil
}

// handle delivers one claimed notification and records its next state.
func (d *PushDelivery) handle(ctx context.Context, notification *model.AppNotification, now time.Time) (err error) {
	ctx, done := d.work.Started(ctx, WorkerPushDelivery)
	outcome := error(nil)
	defer func() { done(errors.Join(err, outcome)) }()

	state, err := d.deliver(ctx, notification)
	if err != nil {
		return err
	}
	if state == model.PushStatePending {
		// Back off a little more on each attempt.
		retryAt := now.Add(time.Duration(notification.PushAttempts) * pushLease)
		if err := d.queue.RetryPush(ctx, notification.ID, retryAt); err != nil {
			return fmt.Errorf("retry push: %w", err)
		}
		return nil
	}
	if state == model.PushStateFailed {
		outcome = errPushNotDelivered
	}
	if err := d.queue.FinishPush(ctx, notification.ID, state); err != nil {
		return fmt.Errorf("finish push: %w", err)
	}
	return nil
}

// deliver returns the notification's next state: sent, skipped (nothing to
// send to, or the category is off), failed, or pending to retry.
func (d *PushDelivery) deliver(ctx context.Context, notification *model.AppNotification) (string, error) {
	if model.PushCategory(notification.Type) == "" || d.now().Sub(notification.CreatedAt) > pushMaxAge {
		return model.PushStateSkipped, nil
	}
	prefs, err := d.preferences.Get(ctx, notification.UserID)
	if err != nil {
		return "", fmt.Errorf("read push preferences: %w", err)
	}
	if !prefs.Allows(notification.Type) {
		return model.PushStateSkipped, nil
	}
	devices, err := d.tokens.ListByUser(ctx, notification.UserID)
	if err != nil {
		return "", fmt.Errorf("read push tokens: %w", err)
	}
	message := pushMessage(notification)
	sent, transient := 0, 0
	for _, device := range devices {
		err := d.sender.Send(ctx, device, message)
		switch {
		case err == nil:
			sent++
		case errors.Is(err, domain.ErrPushTokenRejected):
			if err := d.tokens.DeleteToken(ctx, device.Token); err != nil {
				return "", fmt.Errorf("forget rejected push token: %w", err)
			}
		default:
			transient++
			slog.WarnContext(ctx, "push send failed", "notification_id", notification.ID.Hex(),
				"attempt", notification.PushAttempts, "error", err)
		}
	}
	switch {
	case sent > 0:
		// A device that failed this time is not retried: the others already
		// showed it, and a retry would show it twice there.
		return model.PushStateSent, nil
	case transient > 0 && notification.PushAttempts < pushMaxAttempts:
		return model.PushStatePending, nil
	case transient > 0:
		return model.PushStateFailed, nil
	default:
		return model.PushStateSkipped, nil
	}
}

// pushMessage carries the notification's text and, for the app to open the
// right screen when tapped, its type, id and data.
func pushMessage(notification *model.AppNotification) model.PushMessage {
	data := make(map[string]string, len(notification.Data)+2)
	for key, value := range notification.Data {
		data[key] = value
	}
	data["type"] = notification.Type
	data["notification_id"] = notification.ID.Hex()
	return model.PushMessage{Title: notification.Title, Body: notification.Body, Data: data}
}

// PushWorker drains waiting pushes every interval, sooner while a full batch
// was handled.
type PushWorker struct {
	delivery *PushDelivery
	interval time.Duration
}

func NewPushWorker(delivery *PushDelivery, interval time.Duration) *PushWorker {
	if interval <= 0 {
		interval = 2 * time.Second
	}
	return &PushWorker{delivery: delivery, interval: interval}
}

func (w *PushWorker) Run(ctx context.Context) {
	deliverEvery(ctx, "push", w.interval, pushBatchSize, w.delivery.DeliverPending)
}

// deliverEvery hands out batches every interval, sooner while they are full.
func deliverEvery(
	ctx context.Context,
	what string,
	interval time.Duration,
	batch int,
	deliver func(context.Context, int) (int, error),
) {
	timer := time.NewTimer(0)
	defer timer.Stop()
	for {
		select {
		case <-ctx.Done():
			return
		case <-timer.C:
		}
		handled, err := deliver(ctx, batch)
		if err != nil && ctx.Err() == nil {
			slog.ErrorContext(ctx, what+" delivery failed", "error", err)
		}
		delay := interval
		if handled == batch {
			delay = 0
		}
		timer.Reset(delay)
	}
}
