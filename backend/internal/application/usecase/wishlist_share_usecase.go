package usecase

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"fmt"
	"regexp"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// WishlistShareUsecase lets a customer share the wishlist by a link and take
// that back.
type WishlistShareUsecase struct {
	shares    domain.WishlistShareRepository
	wishlists *EngagementUsecase
}

func NewWishlistShareUsecase(shares domain.WishlistShareRepository, wishlists *EngagementUsecase) *WishlistShareUsecase {
	return &WishlistShareUsecase{shares: shares, wishlists: wishlists}
}

// Get returns the customer's share, nil when the wishlist is private.
func (u *WishlistShareUsecase) Get(ctx context.Context, userID model.ID) (*model.WishlistShare, error) {
	return u.shares.Get(ctx, userID)
}

// Start shares the wishlist, or returns the share there already is.
func (u *WishlistShareUsecase) Start(ctx context.Context, userID model.ID) (*model.WishlistShare, error) {
	code := make([]byte, 16)
	if _, err := rand.Read(code); err != nil {
		return nil, fmt.Errorf("name wishlist share: %w", err)
	}
	share := model.WishlistShare{Code: hex.EncodeToString(code), CreatedAt: time.Now().UTC()}
	if err := u.shares.Start(ctx, userID, share); err != nil {
		return nil, err
	}
	return u.shares.Get(ctx, userID)
}

// Stop makes the wishlist private again; its link never works again.
func (u *WishlistShareUsecase) Stop(ctx context.Context, userID model.ID) error {
	return u.shares.Stop(ctx, userID)
}

var wishlistShareCode = regexp.MustCompile(`^[0-9a-f]{32}$`)

// Products are the products behind a link, ErrNotFound when it does not work
// (any more). Nothing in the answer tells whose wishlist it is.
func (u *WishlistShareUsecase) Products(ctx context.Context, code string) ([]model.Product, error) {
	if !wishlistShareCode.MatchString(code) {
		return nil, domain.ErrNotFound
	}
	owner, err := u.shares.Owner(ctx, code)
	if err != nil {
		return nil, err
	}
	if owner == "" {
		return nil, domain.ErrNotFound
	}
	return u.wishlists.Wishlist(ctx, owner)
}
