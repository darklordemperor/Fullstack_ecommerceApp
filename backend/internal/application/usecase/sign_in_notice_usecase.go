package usecase

import (
	"context"
	"fmt"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// SignInNotice tells a user when a device their account does not know signs
// in: in the app, and by email when the address is confirmed.
type SignInNotice struct {
	sessions      domain.SessionRepository
	notifications domain.NotificationRepository
	tx            domain.TransactionManager
	now           func() time.Time
}

func NewSignInNotice(
	sessions domain.SessionRepository, notifications domain.NotificationRepository, tx domain.TransactionManager,
) *SignInNotice {
	return &SignInNotice{
		sessions: sessions, notifications: notifications, tx: tx,
		now: func() time.Time { return time.Now().UTC() },
	}
}

// SignedIn remembers the session's device and tells the user if it is new.
func (u *SignInNotice) SignedIn(ctx context.Context, userID model.ID, session model.Session) error {
	return u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
		now := u.now()
		known, err := u.sessions.KnownDevices(ctx, userID)
		if err != nil {
			return fmt.Errorf("read known devices: %w", err)
		}
		if len(known) == 0 {
			// Accounts from before devices were remembered know those they
			// are signed in on.
			if known, err = u.signedInDevices(ctx, userID, session.ID, now); err != nil {
				return err
			}
		}
		devices, isNew, changed := model.RememberDevice(known, session.Device, now)
		if !changed {
			return nil
		}
		if err := u.sessions.SaveKnownDevices(ctx, userID, devices); err != nil {
			return fmt.Errorf("save known devices: %w", err)
		}
		if !isNew {
			return nil
		}
		device := model.PlainDeviceName(session.Device)
		name := device
		if name == "" {
			name = "an unknown device"
		}
		return u.notifications.CreateMany(ctx, []model.AppNotification{{
			UserID: userID, Type: model.NotificationTypeNewSignIn,
			Title:     "New sign-in to your account",
			Body:      "Signed in on " + name + ". If this was not you, change your password and sign that device out.",
			Data:      map[string]string{"device": device},
			DedupeKey: "new_sign_in:" + session.ID.Hex(),
		}})
	})
}

func (u *SignInNotice) signedInDevices(
	ctx context.Context, userID, except model.ID, now time.Time,
) ([]model.KnownDevice, error) {
	sessions, err := u.sessions.Active(ctx, userID, now)
	if err != nil {
		return nil, fmt.Errorf("read signed-in devices: %w", err)
	}
	var known []model.KnownDevice
	for _, session := range sessions {
		if session.ID != except {
			known, _, _ = model.RememberDevice(known, session.Device, session.LastUsedAt)
		}
	}
	return known, nil
}
