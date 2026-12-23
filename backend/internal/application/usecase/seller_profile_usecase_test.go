package usecase

import (
	"context"
	"errors"
	"sort"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestSellerProfileFollowIsIdempotent(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	customerID := model.NewID()
	profiles := newSellerProfileFake(sellerID)
	users := &sellerUserFake{users: map[model.ID]*model.User{
		sellerID: {
			ID: sellerID, ShopName: "Ada Shop", SellerStatus: "approved",
		},
		customerID: {ID: customerID},
	}}
	uc := NewSellerProfileUsecase(
		profiles,
		users,
		&checkoutProductRepo{products: map[model.ID]*model.Product{}},
		checkoutTx{},
	)

	first, err := uc.Follow(context.Background(), customerID, sellerID.Hex())
	if err != nil {
		t.Fatalf("first follow failed: %v", err)
	}
	second, err := uc.Follow(context.Background(), customerID, sellerID.Hex())
	if err != nil {
		t.Fatalf("idempotent follow failed: %v", err)
	}
	if !first.Following || !second.Following {
		t.Fatalf("expected following status, first=%+v second=%+v", first, second)
	}
	if profiles.profile.FollowerCount != 1 || profiles.adjustments != 1 {
		t.Fatalf(
			"expected one follower increment, count=%d adjustments=%d",
			profiles.profile.FollowerCount,
			profiles.adjustments,
		)
	}
}

func TestSellerProfileFollowRejectsOwnShop(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	profiles := newSellerProfileFake(sellerID)
	uc := NewSellerProfileUsecase(
		profiles,
		&sellerUserFake{users: map[model.ID]*model.User{
			sellerID: {
				ID: sellerID, ShopName: "Ada Shop", SellerStatus: "approved",
			},
		}},
		&checkoutProductRepo{products: map[model.ID]*model.Product{}},
		checkoutTx{},
	)

	_, err := uc.Follow(context.Background(), sellerID, sellerID.Hex())
	if !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("expected forbidden self-follow, got %v", err)
	}
}

func TestSuspendedSellerProfileIsNotPubliclyResolvable(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	profiles := newSellerProfileFake(sellerID)
	profiles.profile.Status = model.SellerProfileStatusSuspended
	uc := NewSellerProfileUsecase(
		profiles,
		&sellerUserFake{users: map[model.ID]*model.User{
			sellerID: {
				ID: sellerID, ShopName: "Ada Shop", SellerStatus: "approved",
			},
		}},
		&checkoutProductRepo{products: map[model.ID]*model.Product{}},
		checkoutTx{},
	)

	_, err := uc.Profile(context.Background(), profiles.profile.Slug)
	if !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("expected suspended shop to resolve as not found, got %v", err)
	}
}

func TestSellerProfileNotificationPreferenceRequiresExistingFollow(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	customerID := model.NewID()
	profiles := newSellerProfileFake(sellerID)
	uc := NewSellerProfileUsecase(
		profiles,
		&sellerUserFake{users: map[model.ID]*model.User{
			sellerID: {
				ID: sellerID, ShopName: "Ada Shop", SellerStatus: "approved",
			},
			customerID: {ID: customerID},
		}},
		&checkoutProductRepo{products: map[model.ID]*model.Product{}},
		checkoutTx{},
	)
	if _, err := uc.SetNotifications(
		context.Background(), customerID, sellerID.Hex(), false,
	); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("expected missing follow to be rejected, got %v", err)
	}
	if _, err := uc.Follow(
		context.Background(), customerID, sellerID.Hex(),
	); err != nil {
		t.Fatalf("follow failed: %v", err)
	}
	status, err := uc.SetNotifications(
		context.Background(), customerID, sellerID.Hex(), false,
	)
	if err != nil {
		t.Fatalf("preference update failed: %v", err)
	}
	if !status.Following || status.NotificationsEnabled {
		t.Fatalf("expected following with notifications disabled, got %+v", status)
	}
}

func TestSellerProfileFollowRewardIsGrantedOnceEver(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	customerID := model.NewID()
	couponID := model.NewID()
	profiles := newSellerProfileFake(sellerID)
	notifications := &notificationFake{}
	uc := NewSellerProfileUsecase(
		profiles,
		&sellerUserFake{users: map[model.ID]*model.User{
			sellerID: {
				ID: sellerID, ShopName: "Ada Shop", SellerStatus: "approved",
			},
			customerID: {ID: customerID},
		}},
		&checkoutProductRepo{products: map[model.ID]*model.Product{}},
		checkoutTx{},
	).WithMarketplaceGrowth(
		&checkoutOrderRepo{},
		&couponFake{followReward: &model.Coupon{
			ID: couponID, Code: "FOLLOW10",
		}},
		notifications,
	)
	first, err := uc.Follow(context.Background(), customerID, sellerID.Hex())
	if err != nil {
		t.Fatalf("first follow failed: %v", err)
	}
	if first.RewardCouponCode != "FOLLOW10" ||
		len(notifications.created) != 1 {
		t.Fatalf("expected one reward notification, status=%+v notifications=%d",
			first, len(notifications.created))
	}
	if _, err := uc.Unfollow(
		context.Background(), customerID, sellerID.Hex(),
	); err != nil {
		t.Fatalf("unfollow failed: %v", err)
	}
	second, err := uc.Follow(context.Background(), customerID, sellerID.Hex())
	if err != nil {
		t.Fatalf("refollow failed: %v", err)
	}
	if second.RewardCouponCode != "FOLLOW10" ||
		len(notifications.created) != 1 {
		t.Fatalf("reward must not be reissued, status=%+v notifications=%d",
			second, len(notifications.created))
	}
}

func TestCanonicalSellerProfileRequestValidatesPublicImageURLs(t *testing.T) {
	t.Parallel()
	tests := []struct {
		name    string
		request model.SellerProfileRequest
		wantErr bool
	}{
		{
			name: "accepts https images",
			request: model.SellerProfileRequest{
				Description: "  Independent books and stationery  ",
				LogoURL:     "https://cdn.example.com/logo.png",
				BannerURL:   "https://cdn.example.com/banner.png",
				Location:    " Bangkok ",
			},
		},
		{
			name: "rejects insecure image",
			request: model.SellerProfileRequest{
				LogoURL: "http://cdn.example.com/logo.png",
			},
			wantErr: true,
		},
		{
			name: "rejects oversized description",
			request: model.SellerProfileRequest{
				Description: string(make([]byte, 1001)),
			},
			wantErr: true,
		},
	}
	for _, tt := range tests {
		tt := tt
		t.Run(tt.name, func(t *testing.T) {
			t.Parallel()
			got, err := canonicalSellerProfileRequest(tt.request)
			if tt.wantErr {
				if !errors.Is(err, domain.ErrInvalidSellerProfile) {
					t.Fatalf("expected invalid profile, got %v", err)
				}
				return
			}
			if err != nil {
				t.Fatalf("unexpected validation error: %v", err)
			}
			if got.Description != "Independent books and stationery" ||
				got.Location != "Bangkok" {
				t.Fatalf("expected canonical values, got %+v", got)
			}
		})
	}
}

func TestSellerSlugIsStableAndUnique(t *testing.T) {
	t.Parallel()
	firstID := model.NewID()
	secondID := model.NewID()
	first := model.SellerSlug("Ada's Books", firstID)
	if first != model.SellerSlug("Ada's Books", firstID) {
		t.Fatal("expected stable slug for the same seller")
	}
	if first == model.SellerSlug("Ada's Books", secondID) {
		t.Fatal("expected ObjectID suffix to disambiguate duplicate shop names")
	}
}

type sellerProfileFake struct {
	profile     *model.SellerProfile
	follows     map[string]model.SellerFollow
	adjustments int
	rewards     map[string]model.SellerFollowReward
}

func newSellerProfileFake(sellerID model.ID) *sellerProfileFake {
	return &sellerProfileFake{
		profile: &model.SellerProfile{
			ID: model.NewID(), SellerID: sellerID,
			Slug: "ada-shop", ShopName: "Ada Shop",
			Status: model.SellerProfileStatusActive, Verified: true,
			JoinedAt: time.Now().UTC(),
		},
		follows: map[string]model.SellerFollow{},
		rewards: map[string]model.SellerFollowReward{},
	}
}

func (f *sellerProfileFake) EnsureFromUser(
	context.Context,
	*model.User,
) (*model.SellerProfile, error) {
	return f.profile, nil
}

func (f *sellerProfileFake) FindBySellerID(
	_ context.Context,
	sellerID model.ID,
) (*model.SellerProfile, error) {
	if f.profile.SellerID != sellerID {
		return nil, nil
	}
	copy := *f.profile
	return &copy, nil
}

func (f *sellerProfileFake) FindBySlug(
	_ context.Context,
	slug string,
) (*model.SellerProfile, error) {
	if f.profile.Slug != slug {
		return nil, nil
	}
	copy := *f.profile
	return &copy, nil
}

func (f *sellerProfileFake) List(
	context.Context,
	model.SellerProfileQuery,
) (*model.SellerProfilePage, error) {
	return &model.SellerProfilePage{
		Items: []model.SellerProfile{*f.profile},
	}, nil
}

func (*sellerProfileFake) Update(
	context.Context,
	model.ID,
	model.SellerProfileRequest,
) error {
	return nil
}

func (f *sellerProfileFake) AddFollow(
	_ context.Context,
	userID, sellerID model.ID,
) (bool, error) {
	key := userID.Hex() + ":" + sellerID.Hex()
	if _, exists := f.follows[key]; exists {
		return false, nil
	}
	f.follows[key] = model.SellerFollow{
		UserID: userID, SellerID: sellerID, NotificationsEnabled: true,
	}
	return true, nil
}

func (f *sellerProfileFake) RemoveFollow(
	_ context.Context,
	userID, sellerID model.ID,
) (bool, error) {
	key := userID.Hex() + ":" + sellerID.Hex()
	if _, exists := f.follows[key]; !exists {
		return false, nil
	}
	delete(f.follows, key)
	return true, nil
}

func (f *sellerProfileFake) FollowStatus(
	_ context.Context,
	userID, sellerID model.ID,
) (bool, bool, error) {
	follow, exists := f.follows[userID.Hex()+":"+sellerID.Hex()]
	return exists, follow.NotificationsEnabled, nil
}

func (f *sellerProfileFake) AdjustFollowerCount(
	_ context.Context,
	_ model.ID,
	delta int64,
) error {
	f.profile.FollowerCount += delta
	f.adjustments++
	return nil
}

func (f *sellerProfileFake) ListFollowed(
	context.Context,
	model.ID,
	int,
	int,
) (*model.FollowedSellerPage, error) {
	return &model.FollowedSellerPage{}, nil
}

func (f *sellerProfileFake) SetNotifications(
	_ context.Context,
	userID, sellerID model.ID,
	enabled bool,
) (bool, error) {
	key := userID.Hex() + ":" + sellerID.Hex()
	follow, ok := f.follows[key]
	if !ok {
		return false, nil
	}
	follow.NotificationsEnabled = enabled
	f.follows[key] = follow
	return true, nil
}

func (f *sellerProfileFake) ListFollowerIDs(
	_ context.Context,
	sellerID model.ID,
	afterID model.ID,
	limit int,
) ([]model.ID, error) {
	ids := make([]model.ID, 0)
	for _, follow := range f.follows {
		if follow.SellerID == sellerID &&
			follow.NotificationsEnabled &&
			(afterID.IsZero() || follow.UserID.Hex() > afterID.Hex()) {
			ids = append(ids, follow.UserID)
		}
	}
	sort.Slice(ids, func(i, j int) bool {
		return ids[i].Hex() < ids[j].Hex()
	})
	if len(ids) > limit {
		ids = ids[:limit]
	}
	return ids, nil
}

func (f *sellerProfileFake) GrantFollowReward(
	_ context.Context,
	reward model.SellerFollowReward,
) (bool, error) {
	key := reward.UserID.Hex() + ":" + reward.SellerID.Hex()
	if _, exists := f.rewards[key]; exists {
		return false, nil
	}
	f.rewards[key] = reward
	return true, nil
}

func (f *sellerProfileFake) FindFollowReward(
	_ context.Context,
	userID model.ID,
	sellerID model.ID,
) (*model.SellerFollowReward, error) {
	reward, ok := f.rewards[userID.Hex()+":"+sellerID.Hex()]
	if !ok {
		return nil, nil
	}
	return &reward, nil
}

type notificationFake struct {
	created []model.AppNotification
}

func (f *notificationFake) CreateMany(
	_ context.Context,
	notifications []model.AppNotification,
) error {
	f.created = append(f.created, notifications...)
	return nil
}

func (*notificationFake) List(
	context.Context,
	model.ID,
	int,
	int,
	bool,
) (*model.NotificationPage, error) {
	return &model.NotificationPage{}, nil
}

func (*notificationFake) MarkRead(
	context.Context,
	model.ID,
	model.ID,
) (bool, error) {
	return true, nil
}

func (*notificationFake) MarkAllRead(context.Context, model.ID) error {
	return nil
}

type sellerUserFake struct {
	users map[model.ID]*model.User
}

func (*sellerUserFake) Create(context.Context, *model.User) error { return nil }
func (*sellerUserFake) FindByEmail(context.Context, string) (*model.User, error) {
	return nil, nil
}
func (f *sellerUserFake) FindByID(
	_ context.Context,
	id model.ID,
) (*model.User, error) {
	return f.users[id], nil
}
func (*sellerUserFake) FindAll(context.Context) ([]model.User, error) { return nil, nil }
func (*sellerUserFake) SetBanned(context.Context, model.ID, bool) error {
	return nil
}
func (*sellerUserFake) UpdateProfile(
	context.Context,
	model.ID,
	model.UpdateProfileRequest,
) error {
	return nil
}
func (*sellerUserFake) ApplySeller(
	context.Context,
	model.ID,
	model.SellerApplyRequest,
) error {
	return nil
}
func (*sellerUserFake) ApproveSeller(context.Context, model.ID) error { return nil }

func (*sellerUserFake) MarkEmailVerified(context.Context, model.ID, time.Time) error { return nil }

func (*sellerUserFake) UpdatePassword(context.Context, model.ID, string, time.Time) error {
	return nil
}

func (*sellerUserFake) Page(context.Context, model.PageRequest, model.UserListFilter) ([]model.User, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (*sellerProfileFake) SetHoliday(context.Context, model.ID, string, string) error { return nil }
