package usecase

import (
	"context"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type NotificationUsecase struct {
	notifications domain.NotificationRepository
}

func NewNotificationUsecase(notifications domain.NotificationRepository) *NotificationUsecase {
	return &NotificationUsecase{notifications: notifications}
}

func (u *NotificationUsecase) List(
	ctx context.Context,
	userID model.ID,
	page, limit int,
	unreadOnly bool,
) (*model.NotificationPage, error) {
	return u.notifications.List(ctx, userID, page, limit, unreadOnly)
}

func (u *NotificationUsecase) MarkRead(
	ctx context.Context,
	userID, notificationID model.ID,
) error {
	updated, err := u.notifications.MarkRead(ctx, userID, notificationID)
	if err != nil {
		return err
	}
	if !updated {
		return domain.ErrNotFound
	}
	return nil
}

func (u *NotificationUsecase) MarkAllRead(
	ctx context.Context,
	userID model.ID,
) error {
	return u.notifications.MarkAllRead(ctx, userID)
}
