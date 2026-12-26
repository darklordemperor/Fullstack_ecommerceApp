package usecase

import (
	"context"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type unreadNotifications interface {
	CountUnread(ctx context.Context, userID model.ID) (int64, error)
}

// TabBadgesUsecase counts what the app's tab bar shows, so that the app can
// start without loading the cart and the notifications themselves.
type TabBadgesUsecase struct {
	carts         domain.CartRepository
	notifications unreadNotifications
}

func NewTabBadgesUsecase(carts domain.CartRepository, notifications unreadNotifications) *TabBadgesUsecase {
	return &TabBadgesUsecase{carts: carts, notifications: notifications}
}

func (u *TabBadgesUsecase) Get(ctx context.Context, userID model.ID) (*model.TabBadges, error) {
	cart, err := u.carts.Get(ctx, userID)
	if err != nil {
		return nil, err
	}
	products := map[model.ID]struct{}{}
	if cart != nil {
		for _, item := range cart.Items {
			products[item.ProductID] = struct{}{}
		}
	}
	unread, err := u.notifications.CountUnread(ctx, userID)
	if err != nil {
		return nil, err
	}
	return &model.TabBadges{CartProducts: len(products), UnreadNotifications: unread}, nil
}
