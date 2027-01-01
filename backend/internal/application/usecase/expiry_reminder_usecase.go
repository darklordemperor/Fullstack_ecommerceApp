package usecase

import (
	"context"
	"fmt"
	"slices"
	"strconv"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// expiryReminders finds what expires soon and was not named yet.
type expiryReminders interface {
	CustomersWithExpiringPoints(ctx context.Context, now time.Time, limit int) ([]model.ID, error)
	MarkPoints(ctx context.Context, userID model.ID, until time.Time) error
	CustomersWithEndingVouchers(ctx context.Context, now time.Time, limit int) ([]model.ID, error)
	EndingVouchers(ctx context.Context, userID model.ID, now time.Time) ([]model.ID, error)
	MarkVouchers(ctx context.Context, userID model.ID, couponIDs []model.ID) error
}

type expiryReminderPoints interface {
	OpenLots(ctx context.Context, userID model.ID, now time.Time) ([]model.PointLot, error)
}

type expiryReminderVouchers interface {
	List(ctx context.Context, userID model.ID) ([]model.WalletVoucher, error)
}

type notificationPreferenceReader interface {
	Get(ctx context.Context, userID model.ID) (model.NotificationPreferences, error)
}

// ExpiryReminderUsecase tells customers once that points or saved vouchers
// they can still use are about to expire.
type ExpiryReminderUsecase struct {
	reminders     expiryReminders
	points        expiryReminderPoints
	vouchers      expiryReminderVouchers
	preferences   notificationPreferenceReader
	notifications domain.NotificationRepository
	work          WorkObserver
	now           func() time.Time
}

func NewExpiryReminderUsecase(
	reminders expiryReminders, points expiryReminderPoints, vouchers expiryReminderVouchers,
	preferences notificationPreferenceReader, notifications domain.NotificationRepository, work WorkObserver,
) *ExpiryReminderUsecase {
	return &ExpiryReminderUsecase{
		reminders: reminders, points: points, vouchers: vouchers, preferences: preferences,
		notifications: notifications, work: work, now: func() time.Time { return time.Now().UTC() },
	}
}

const expiryReminderBatchSize = 100

// RunPoints looks for expiring points on an interval.
func (u *ExpiryReminderUsecase) RunPoints(interval time.Duration) func(context.Context) {
	return func(ctx context.Context) {
		sweep(ctx, "points expiry reminder", interval, expiryReminderBatchSize, u.RemindPoints)
	}
}

// RunVouchers looks for ending vouchers on an interval.
func (u *ExpiryReminderUsecase) RunVouchers(interval time.Duration) func(context.Context) {
	return func(ctx context.Context) {
		sweep(ctx, "voucher expiry reminder", interval, expiryReminderBatchSize, u.RemindVouchers)
	}
}

// RemindPoints decides the expiring points of up to limit customers and
// returns how many. Like the other reminders it writes the notification, with
// a dedupe key, before it marks what the notification was about.
func (u *ExpiryReminderUsecase) RemindPoints(ctx context.Context, limit int) (int, error) {
	return u.each(ctx, limit, u.reminders.CustomersWithExpiringPoints, u.remindPoints)
}

// RemindVouchers does the same for saved vouchers.
func (u *ExpiryReminderUsecase) RemindVouchers(ctx context.Context, limit int) (int, error) {
	return u.each(ctx, limit, u.reminders.CustomersWithEndingVouchers, u.remindVouchers)
}

func (u *ExpiryReminderUsecase) each(
	ctx context.Context, limit int,
	find func(context.Context, time.Time, int) ([]model.ID, error),
	remind func(ctx context.Context, userID model.ID, now time.Time, wanted bool) error,
) (int, error) {
	now := u.now()
	customers, err := find(ctx, now, limit)
	if err != nil {
		return 0, err
	}
	u.work.Polled(WorkerExpiryReminder)
	for i, userID := range customers {
		itemCtx, done := u.work.Started(ctx, WorkerExpiryReminder)
		preferences, err := u.preferences.Get(itemCtx, userID)
		if err == nil {
			err = remind(itemCtx, userID, now, preferences.ExpiryReminders)
		}
		done(err)
		if err != nil {
			return i, fmt.Errorf("remind of what expires: %w", err)
		}
	}
	return len(customers), nil
}

func (u *ExpiryReminderUsecase) remindPoints(ctx context.Context, userID model.ID, now time.Time, wanted bool) error {
	until := now.Add(model.PointsReminderSpan)
	lots, err := u.points.OpenLots(ctx, userID, now)
	if err != nil {
		return err
	}
	points := 0
	for _, lot := range lots {
		if !lot.ExpiresAt.After(until) {
			points += lot.Left
		}
	}
	if wanted && points > 0 {
		first := lots[0]
		if err := u.notifications.CreateMany(ctx, []model.AppNotification{{
			UserID: userID,
			Type:   model.NotificationTypePointsExpiring,
			Title:  "Points about to expire",
			Body:   fmt.Sprintf("%d of your points expire soon, the first on %s.", points, model.BangkokDay(first.ExpiresAt)),
			Data: map[string]string{
				"points": strconv.Itoa(points), "day": model.BangkokDay(first.ExpiresAt),
			},
			DedupeKey: "points_expiring:" + first.ID.Hex(),
		}}); err != nil {
			return err
		}
	}
	return u.reminders.MarkPoints(ctx, userID, until)
}

func (u *ExpiryReminderUsecase) remindVouchers(ctx context.Context, userID model.ID, now time.Time, wanted bool) error {
	ending, err := u.reminders.EndingVouchers(ctx, userID, now)
	if err != nil || len(ending) == 0 {
		return err
	}
	if wanted {
		// The wallet knows which can still be used, the first to end on top.
		vouchers, err := u.vouchers.List(ctx, userID)
		if err != nil {
			return err
		}
		vouchers = slices.DeleteFunc(vouchers, func(voucher model.WalletVoucher) bool {
			return voucher.State != model.WalletVoucherReady || !slices.Contains(ending, voucher.ID)
		})
		if len(vouchers) > 0 {
			if err := u.notifications.CreateMany(ctx, []model.AppNotification{voucherReminder(userID, vouchers)}); err != nil {
				return err
			}
		}
	}
	return u.reminders.MarkVouchers(ctx, userID, ending)
}

func voucherReminder(userID model.ID, vouchers []model.WalletVoucher) model.AppNotification {
	first, more := vouchers[0], len(vouchers)-1
	day := model.BangkokDay(first.EndsAt)
	body := fmt.Sprintf("%s from %s ends on %s.", first.Code, first.ShopName, day)
	if more > 0 {
		body = fmt.Sprintf("%s from %s ends on %s, and %d more end soon.", first.Code, first.ShopName, day, more)
	}
	return model.AppNotification{
		UserID: userID,
		Type:   model.NotificationTypeVouchersExpiring,
		Title:  "Use your voucher before it ends",
		Body:   body,
		Data: map[string]string{
			"code": first.Code, "shop": first.ShopName, "day": day, "more": strconv.Itoa(more),
		},
		DedupeKey: fmt.Sprintf("vouchers_expiring:%s:%s", userID.Hex(), first.ID.Hex()),
	}
}
