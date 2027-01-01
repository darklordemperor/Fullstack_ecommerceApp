package usecase

import (
	"context"
	"net/url"
	"sort"
	"strings"
	"time"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type SellerProfileUsecase struct {
	profiles      domain.SellerProfileRepository
	users         domain.UserRepository
	products      domain.ProductRepository
	tx            domain.TransactionManager
	orders        domain.OrderRepository
	coupons       domain.CouponRepository
	notifications domain.NotificationRepository
}

func (u *SellerProfileUsecase) WithMarketplaceGrowth(
	orders domain.OrderRepository,
	coupons domain.CouponRepository,
	notifications domain.NotificationRepository,
) *SellerProfileUsecase {
	u.orders = orders
	u.coupons = coupons
	u.notifications = notifications
	return u
}

func NewSellerProfileUsecase(
	profiles domain.SellerProfileRepository,
	users domain.UserRepository,
	products domain.ProductRepository,
	tx domain.TransactionManager,
) *SellerProfileUsecase {
	return &SellerProfileUsecase{
		profiles: profiles,
		users:    users,
		products: products,
		tx:       tx,
	}
}

func (u *SellerProfileUsecase) List(
	ctx context.Context,
	query model.SellerProfileQuery,
) (*model.SellerProfilePage, error) {
	query.Search = strings.TrimSpace(query.Search)
	query.Sort = strings.TrimSpace(query.Sort)
	return u.profiles.List(ctx, query)
}

func (u *SellerProfileUsecase) Profile(
	ctx context.Context,
	key string,
) (*model.SellerProfileView, error) {
	profile, err := u.resolveProfile(ctx, key)
	if err != nil {
		return nil, err
	}
	categories, err := u.products.CategoriesBySeller(ctx, profile.SellerID)
	if err != nil {
		return nil, err
	}
	sort.Strings(categories)
	metrics := model.SellerPublicMetrics{}
	if u.orders != nil {
		loaded, err := u.orders.SellerPublicMetrics(ctx, profile.SellerID)
		if err != nil {
			return nil, err
		}
		if loaded != nil {
			metrics = *loaded
		}
	}
	products, err := u.products.FindBySeller(ctx, profile.SellerID)
	if err != nil {
		return nil, err
	}
	// Reviews of hidden products still count: hiding one is no way to shed a
	// bad rating.
	var ratingTotal float64
	var onSale int64
	for _, product := range products {
		if !product.Hidden {
			onSale++
		}
		ratingTotal += product.RatingAverage * float64(product.RatingCount)
		metrics.RatingCount += product.RatingCount
	}
	if metrics.RatingCount > 0 {
		metrics.RatingAverage = ratingTotal / float64(metrics.RatingCount)
	}
	estimate := profile.DeliveryTimes().Estimate(time.Now(), profile.HolidayUntil, profile.DaysOff())
	return &model.SellerProfileView{
		SellerProfile:          *profile,
		EstimatedDeliveryFrom:  estimate.From,
		EstimatedDeliveryUntil: estimate.Until,
		ProductCount:           onSale,
		Categories:             categories,
		Metrics:                metrics,
	}, nil
}

func (u *SellerProfileUsecase) Products(
	ctx context.Context,
	key string,
	query model.ProductQuery,
) (*model.ProductPage, error) {
	profile, err := u.resolveProfile(ctx, key)
	if err != nil {
		return nil, err
	}
	query.SellerID = &profile.SellerID
	return u.products.FindPage(ctx, query)
}

func (u *SellerProfileUsecase) MyProfile(
	ctx context.Context,
	sellerID model.ID,
) (*model.SellerProfileView, error) {
	return u.Profile(ctx, sellerID.Hex())
}

func (u *SellerProfileUsecase) UpdateMine(
	ctx context.Context,
	sellerID model.ID,
	req model.SellerProfileRequest,
) (*model.SellerProfileView, error) {
	canonical, err := canonicalSellerProfileRequest(req)
	if err != nil {
		return nil, err
	}
	user, err := u.approvedSeller(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	if _, err := u.profiles.EnsureFromUser(ctx, user); err != nil {
		return nil, err
	}
	if err := u.profiles.Update(ctx, sellerID, canonical); err != nil {
		return nil, err
	}
	return u.MyProfile(ctx, sellerID)
}

// SetHoliday closes the seller's shop until its return date. The shop and its
// products stay visible; checkout refuses its products until then.
func (u *SellerProfileUsecase) SetHoliday(
	ctx context.Context,
	sellerID model.ID,
	req model.ShopHolidayRequest,
) (*model.SellerProfileView, error) {
	message := strings.TrimSpace(req.Message)
	if !model.ValidHolidayUntil(req.Until, time.Now()) ||
		utf8.RuneCountInString(message) > model.MaxShopHolidayMessage {
		return nil, domain.ErrInvalidShopHoliday
	}
	return u.setHoliday(ctx, sellerID, req.Until, message)
}

// EndHoliday opens the shop again; an open shop stays open.
func (u *SellerProfileUsecase) EndHoliday(ctx context.Context, sellerID model.ID) (*model.SellerProfileView, error) {
	return u.setHoliday(ctx, sellerID, "", "")
}

func (u *SellerProfileUsecase) setHoliday(
	ctx context.Context,
	sellerID model.ID,
	until, message string,
) (*model.SellerProfileView, error) {
	user, err := u.approvedSeller(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	if _, err := u.profiles.EnsureFromUser(ctx, user); err != nil {
		return nil, err
	}
	if err := u.profiles.SetHoliday(ctx, sellerID, until, message); err != nil {
		return nil, err
	}
	return u.MyProfile(ctx, sellerID)
}

func (u *SellerProfileUsecase) Follow(
	ctx context.Context,
	userID model.ID,
	sellerKey string,
) (*model.SellerFollowStatus, error) {
	profile, err := u.resolveProfile(ctx, sellerKey)
	if err != nil {
		return nil, err
	}
	if profile.SellerID == userID {
		return nil, domain.ErrForbidden
	}
	if err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		created, err := u.profiles.AddFollow(txCtx, userID, profile.SellerID)
		if err != nil || !created {
			return err
		}
		if err := u.profiles.AdjustFollowerCount(
			txCtx, profile.SellerID, 1,
		); err != nil {
			return err
		}
		return u.grantFollowReward(txCtx, userID, profile)
	}); err != nil {
		return nil, err
	}
	return u.FollowStatus(ctx, userID, sellerKey)
}

func (u *SellerProfileUsecase) grantFollowReward(
	ctx context.Context,
	userID model.ID,
	profile *model.SellerProfile,
) error {
	if u.coupons == nil {
		return nil
	}
	coupon, err := u.coupons.FindActiveFollowReward(ctx, profile.SellerID)
	if err != nil || coupon == nil {
		return err
	}
	granted, err := u.profiles.GrantFollowReward(ctx, model.SellerFollowReward{
		UserID:   userID,
		SellerID: profile.SellerID,
		CouponID: coupon.ID,
		Code:     coupon.Code,
	})
	if err != nil || !granted || u.notifications == nil {
		return err
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: userID,
		Type:   model.NotificationTypeFollowReward,
		Title:  "Follower voucher unlocked",
		Body:   "You unlocked voucher " + coupon.Code + " from " + profile.ShopName + ".",
		Data: map[string]string{
			"seller_id":   profile.SellerID.Hex(),
			"coupon_id":   coupon.ID.Hex(),
			"coupon_code": coupon.Code,
		},
		DedupeKey: "follow-reward:" + profile.SellerID.Hex() + ":" + userID.Hex(),
	}})
}

func (u *SellerProfileUsecase) Unfollow(
	ctx context.Context,
	userID model.ID,
	sellerKey string,
) (*model.SellerFollowStatus, error) {
	profile, err := u.resolveProfile(ctx, sellerKey)
	if err != nil {
		return nil, err
	}
	if err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		removed, err := u.profiles.RemoveFollow(txCtx, userID, profile.SellerID)
		if err != nil || !removed {
			return err
		}
		return u.profiles.AdjustFollowerCount(txCtx, profile.SellerID, -1)
	}); err != nil {
		return nil, err
	}
	return u.FollowStatus(ctx, userID, sellerKey)
}

func (u *SellerProfileUsecase) FollowStatus(
	ctx context.Context,
	userID model.ID,
	sellerKey string,
) (*model.SellerFollowStatus, error) {
	profile, err := u.resolveProfile(ctx, sellerKey)
	if err != nil {
		return nil, err
	}
	following, notificationsEnabled, err := u.profiles.FollowStatus(
		ctx, userID, profile.SellerID,
	)
	if err != nil {
		return nil, err
	}
	reward, err := u.profiles.FindFollowReward(ctx, userID, profile.SellerID)
	if err != nil {
		return nil, err
	}
	rewardCode := ""
	if reward != nil {
		rewardCode = reward.Code
	}
	return &model.SellerFollowStatus{
		SellerID:             profile.SellerID,
		Following:            following,
		NotificationsEnabled: notificationsEnabled,
		FollowerCount:        profile.FollowerCount,
		RewardCouponCode:     rewardCode,
	}, nil
}

func (u *SellerProfileUsecase) SetNotifications(
	ctx context.Context,
	userID model.ID,
	sellerKey string,
	enabled bool,
) (*model.SellerFollowStatus, error) {
	profile, err := u.resolveProfile(ctx, sellerKey)
	if err != nil {
		return nil, err
	}
	updated, err := u.profiles.SetNotifications(
		ctx, userID, profile.SellerID, enabled,
	)
	if err != nil {
		return nil, err
	}
	if !updated {
		return nil, domain.ErrNotFound
	}
	return u.FollowStatus(ctx, userID, sellerKey)
}

func (u *SellerProfileUsecase) Vouchers(
	ctx context.Context,
	sellerKey string,
	limit int,
) ([]model.ShopVoucher, error) {
	profile, err := u.resolveProfile(ctx, sellerKey)
	if err != nil {
		return nil, err
	}
	if u.coupons == nil {
		return []model.ShopVoucher{}, nil
	}
	return u.coupons.ListPublicBySeller(ctx, profile.SellerID, limit)
}

func (u *SellerProfileUsecase) Followed(
	ctx context.Context,
	userID model.ID,
	page, limit int,
) (*model.FollowedSellerPage, error) {
	return u.profiles.ListFollowed(ctx, userID, page, limit)
}

// Resolve finds a shop by its id or slug.
func (u *SellerProfileUsecase) Resolve(ctx context.Context, key string) (*model.SellerProfile, error) {
	return u.resolveProfile(ctx, key)
}

func (u *SellerProfileUsecase) resolveProfile(
	ctx context.Context,
	key string,
) (*model.SellerProfile, error) {
	key = strings.TrimSpace(key)
	if key == "" {
		return nil, domain.ErrNotFound
	}
	var (
		profile *model.SellerProfile
		err     error
	)
	sellerID, idErr := model.IDFromHex(key)
	if idErr == nil {
		profile, err = u.profiles.FindBySellerID(ctx, sellerID)
	} else {
		profile, err = u.profiles.FindBySlug(ctx, strings.ToLower(key))
	}
	if err != nil {
		return nil, err
	}
	if profile == nil && idErr == nil {
		user, userErr := u.approvedSeller(ctx, sellerID)
		if userErr != nil {
			return nil, userErr
		}
		profile, err = u.profiles.EnsureFromUser(ctx, user)
		if err != nil {
			return nil, err
		}
	}
	if profile == nil {
		return nil, domain.ErrNotFound
	}
	if profile.Status != model.SellerProfileStatusActive {
		return nil, domain.ErrNotFound
	}
	if _, err := u.approvedSeller(ctx, profile.SellerID); err != nil {
		return nil, err
	}
	return profile, nil
}

func (u *SellerProfileUsecase) approvedSeller(
	ctx context.Context,
	sellerID model.ID,
) (*model.User, error) {
	user, err := u.users.FindByID(ctx, sellerID)
	if err != nil {
		return nil, err
	}
	if user == nil || user.Banned || user.SellerStatus != "approved" {
		return nil, domain.ErrNotFound
	}
	return user, nil
}

func canonicalSellerProfileRequest(
	req model.SellerProfileRequest,
) (model.SellerProfileRequest, error) {
	req.Description = strings.TrimSpace(req.Description)
	req.LogoURL = strings.TrimSpace(req.LogoURL)
	req.BannerURL = strings.TrimSpace(req.BannerURL)
	req.Location = strings.TrimSpace(req.Location)
	req.ShippingPolicy = strings.TrimSpace(req.ShippingPolicy)
	req.ReturnPolicy = strings.TrimSpace(req.ReturnPolicy)
	if len(req.Description) > 1000 || len(req.Location) > 120 ||
		len(req.ShippingPolicy) > 2000 || len(req.ReturnPolicy) > 2000 ||
		req.ShippingFeeSatang < 0 || req.ShippingFeeSatang > model.MaxShippingFeeSatang ||
		req.FreeShippingMinSatang < 0 || req.FreeShippingMinSatang > model.MaxFreeShippingMinSatang ||
		!validDeliveryTimes(req) ||
		!validPublicImageURL(req.LogoURL) || !validPublicImageURL(req.BannerURL) {
		return model.SellerProfileRequest{}, domain.ErrInvalidSellerProfile
	}
	off, valid := model.ShopDaysOff{Weekdays: req.ClosedWeekdays, Dates: req.ClosedDates}.Normalized(time.Now())
	if !valid {
		return model.SellerProfileRequest{}, domain.ErrInvalidSellerProfile
	}
	// What the request leaves out stays out, so the stored days are kept.
	if req.ClosedWeekdays != nil {
		req.ClosedWeekdays = append([]int{}, off.Weekdays...)
	}
	if req.ClosedDates != nil {
		req.ClosedDates = off.Dates
	}
	return req, nil
}

func validDeliveryTimes(req model.SellerProfileRequest) bool {
	times, changed := req.DeliveryTimes()
	return !changed || times.Valid()
}

func validPublicImageURL(raw string) bool {
	if raw == "" {
		return true
	}
	if len(raw) > 2048 {
		return false
	}
	parsed, err := url.ParseRequestURI(raw)
	return err == nil && parsed.Scheme == "https" && parsed.Host != ""
}
