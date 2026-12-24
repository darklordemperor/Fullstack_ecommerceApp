package usecase

import (
	"context"
	"fmt"
	"math"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type EngagementUsecase struct {
	engagement domain.EngagementRepository
	products   domain.ProductRepository
	orders     domain.OrderRepository
	users      domain.UserRepository
	tx         domain.TransactionManager
	photos     ReviewPhotoStore
}

// ReviewPhotoStore stores review photos and recognizes the URLs it issued.
type ReviewPhotoStore interface {
	Upload(ctx context.Context, purpose string, data []byte) (*model.UploadedImage, error)
	ReviewPhotoKey(url string) (string, bool)
}

// WithReviewPhotos enables photo upload and attachment; without it a review
// with photos is refused.
func (u *EngagementUsecase) WithReviewPhotos(photos ReviewPhotoStore) *EngagementUsecase {
	u.photos = photos
	return u
}

// UploadReviewPhoto stores a photo for a review of productID. Only a
// customer with a delivered purchase of the product may upload, so the
// endpoint cannot serve as free image hosting.
func (u *EngagementUsecase) UploadReviewPhoto(
	ctx context.Context,
	customerID, productID model.ID,
	data []byte,
) (*model.UploadedImage, error) {
	if u.photos == nil {
		return nil, domain.ErrInvalidReviewPhoto
	}
	if err := u.requireDeliveredPurchase(ctx, customerID, productID); err != nil {
		return nil, err
	}
	return u.photos.Upload(ctx, model.ImagePurposeReview, data)
}

func (u *EngagementUsecase) requireDeliveredPurchase(ctx context.Context, customerID, productID model.ID) error {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	verified, err := u.orders.HasDeliveredProduct(ctx, customerID, productID)
	if err != nil {
		return err
	}
	if !verified {
		return domain.ErrReviewNotVerified
	}
	return nil
}

// reviewPhotos validates the requested photo URLs: at most MaxReviewPhotos,
// no repeats, each one a review photo this store issued.
func (u *EngagementUsecase) reviewPhotos(urls []string) ([]model.ReviewPhoto, error) {
	photos := make([]model.ReviewPhoto, 0, len(urls))
	if len(urls) == 0 {
		return photos, nil
	}
	if u.photos == nil || len(urls) > model.MaxReviewPhotos {
		return nil, domain.ErrInvalidReviewPhoto
	}
	seen := map[string]bool{}
	for _, url := range urls {
		if _, ok := u.photos.ReviewPhotoKey(url); !ok || seen[url] {
			return nil, domain.ErrInvalidReviewPhoto
		}
		seen[url] = true
		photos = append(photos, model.ReviewPhoto{URL: url, ThumbnailURL: model.ThumbnailURLFor(url)})
	}
	return photos, nil
}

func NewEngagementUsecase(
	engagement domain.EngagementRepository,
	products domain.ProductRepository,
	orders domain.OrderRepository,
	users domain.UserRepository,
	tx domain.TransactionManager,
) *EngagementUsecase {
	return &EngagementUsecase{
		engagement: engagement, products: products, orders: orders, users: users, tx: tx,
	}
}

func (u *EngagementUsecase) AddWishlist(
	ctx context.Context,
	userID, productID model.ID,
) error {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		added, err := u.engagement.AddWishlist(txCtx, &model.WishlistEntry{
			UserID: userID, ProductID: productID,
		})
		if err != nil || !added {
			return err
		}
		return u.products.IncrementWishlist(txCtx, productID, 1)
	})
}

func (u *EngagementUsecase) RemoveWishlist(
	ctx context.Context,
	userID, productID model.ID,
) error {
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		removed, err := u.engagement.RemoveWishlist(txCtx, userID, productID)
		if err != nil || !removed {
			return err
		}
		return u.products.IncrementWishlist(txCtx, productID, -1)
	})
}

func (u *EngagementUsecase) IsWishlisted(
	ctx context.Context,
	userID, productID model.ID,
) (bool, error) {
	return u.engagement.IsWishlisted(ctx, userID, productID)
}

func (u *EngagementUsecase) Wishlist(
	ctx context.Context,
	userID model.ID,
) ([]model.Product, error) {
	ids, err := u.engagement.WishlistProductIDs(ctx, userID, 100)
	if err != nil {
		return nil, err
	}
	return u.products.FindByIDs(ctx, ids)
}

func (u *EngagementUsecase) RecordView(
	ctx context.Context,
	userID, productID model.ID,
) error {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		firstView, err := u.engagement.RecordView(txCtx, &model.RecentlyViewedEntry{
			UserID: userID, ProductID: productID,
		})
		if err != nil || !firstView {
			return err
		}
		return u.products.IncrementUniqueViews(txCtx, productID, 1)
	})
}

func (u *EngagementUsecase) RecentlyViewed(
	ctx context.Context,
	userID model.ID,
) ([]model.Product, error) {
	ids, err := u.engagement.RecentProductIDs(ctx, userID, 20)
	if err != nil {
		return nil, err
	}
	return u.products.FindByIDs(ctx, ids)
}

func (u *EngagementUsecase) Reviews(
	ctx context.Context,
	productID model.ID,
	sort string,
	page, limit int,
) (*model.ReviewPage, error) {
	return u.engagement.ReviewPage(ctx, productID, sort, page, limit)
}

func (u *EngagementUsecase) ReviewEligibility(
	ctx context.Context,
	customerID, productID model.ID,
) (*model.ReviewEligibility, error) {
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return nil, err
	}
	if product == nil {
		return nil, domain.ErrNotFound
	}
	eligible, err := u.orders.HasDeliveredProduct(ctx, customerID, productID)
	if err != nil {
		return nil, err
	}
	reason := model.ReviewEligibilityDeliveredPurchaseRequired
	if eligible {
		reason = model.ReviewEligibilityEligible
	}
	return &model.ReviewEligibility{
		Eligible: eligible,
		Reason:   reason,
	}, nil
}

func (u *EngagementUsecase) Review(
	ctx context.Context,
	customerID, productID model.ID,
	req model.ReviewRequest,
) error {
	req.Title = strings.TrimSpace(req.Title)
	req.Body = strings.TrimSpace(req.Body)
	if req.Rating < 1 || req.Rating > 5 || len(req.Title) < 3 ||
		len(req.Title) > 120 || len(req.Body) < 10 || len(req.Body) > 2_000 {
		return domain.ErrInvalidProduct
	}
	photos, err := u.reviewPhotos(req.Photos)
	if err != nil {
		return err
	}
	if err := u.requireDeliveredPurchase(ctx, customerID, productID); err != nil {
		return err
	}
	product, err := u.products.FindByID(ctx, productID)
	if err != nil {
		return err
	}
	if product == nil {
		return domain.ErrNotFound
	}
	user, err := u.users.FindByID(ctx, customerID)
	if err != nil {
		return err
	}
	if user == nil {
		return domain.ErrNotFound
	}
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		if err := u.engagement.UpsertReview(txCtx, &model.Review{
			ProductID: productID, CustomerID: customerID, SellerID: product.SellerID,
			CustomerName: strings.TrimSpace(user.Name + " " + user.Lastname),
			Rating:       req.Rating, Title: req.Title, Body: req.Body, VerifiedPurchase: true,
			Photos: photos,
		}); err != nil {
			return err
		}
		summary, err := u.engagement.ReviewSummary(txCtx, productID)
		if err != nil {
			return err
		}
		return u.products.UpdateRating(txCtx, productID, summary)
	})
}

type CouponUsecase struct {
	coupons  domain.CouponRepository
	products domain.ProductRepository
	outbox   domain.NotificationOutboxRepository
	tx       domain.TransactionManager
}

func (u *CouponUsecase) WithFollowerFanout(
	outbox domain.NotificationOutboxRepository,
	tx domain.TransactionManager,
) *CouponUsecase {
	u.outbox = outbox
	u.tx = tx
	return u
}

func NewCouponUsecase(
	coupons domain.CouponRepository,
	optionalProducts ...domain.ProductRepository,
) *CouponUsecase {
	var products domain.ProductRepository
	if len(optionalProducts) > 0 {
		products = optionalProducts[0]
	}
	return &CouponUsecase{coupons: coupons, products: products}
}

func (u *CouponUsecase) Create(
	ctx context.Context,
	req model.CouponRequest,
) (*model.Coupon, error) {
	return u.CreatePlatform(ctx, model.ID(""), req)
}

func (u *CouponUsecase) CreatePlatform(
	ctx context.Context,
	adminID model.ID,
	req model.CouponRequest,
) (*model.Coupon, error) {
	coupon, err := u.canonicalCoupon(ctx, model.CouponOwnerPlatform, nil, req)
	if err != nil {
		return nil, err
	}
	if adminID.IsZero() {
		coupon.CreatedByRole = "system"
	} else {
		coupon.CreatedByID = &adminID
		coupon.CreatedByRole = "admin"
	}
	if err := u.coupons.Create(ctx, coupon); err != nil {
		return nil, err
	}
	return coupon, nil
}

func (u *CouponUsecase) CreateSeller(
	ctx context.Context,
	sellerID model.ID,
	req model.CouponRequest,
) (*model.Coupon, error) {
	coupon, err := u.canonicalCoupon(ctx, model.CouponOwnerSeller, &sellerID, req)
	if err != nil {
		return nil, err
	}
	coupon.CreatedByID = &sellerID
	coupon.CreatedByRole = "seller"
	create := func(writeCtx context.Context) error {
		if err := u.coupons.Create(writeCtx, coupon); err != nil {
			return err
		}
		if u.outbox == nil || !coupon.Active ||
			coupon.Visibility == model.CouponVisibilityCodeOnly {
			return nil
		}
		return u.enqueueVoucher(writeCtx, coupon, "published")
	}
	if u.tx != nil {
		if err := u.tx.WithinTransaction(ctx, create); err != nil {
			return nil, err
		}
	} else if err := create(ctx); err != nil {
		return nil, err
	}
	return coupon, nil
}

func (u *CouponUsecase) canonicalCoupon(
	ctx context.Context,
	ownerType string,
	ownerID *model.ID,
	req model.CouponRequest,
) (*model.Coupon, error) {
	req.Code = strings.ToUpper(strings.TrimSpace(req.Code))
	req.Description = strings.TrimSpace(req.Description)
	if req.Code == "" || len(req.Code) > 32 || req.Description == "" ||
		(req.DiscountType != model.CouponDiscountPercent &&
			req.DiscountType != model.CouponDiscountFixed) ||
		req.DiscountValue <= 0 || req.MinSpendSatang < 0 ||
		req.MaxDiscountSatang < 0 || req.MaxUses < 0 ||
		req.PerUserLimit < 0 || req.PerUserLimit > 10 ||
		req.BudgetSatang < 0 ||
		!req.EndsAt.After(req.StartsAt) {
		return nil, domain.ErrCouponInvalid
	}
	if req.DiscountType == model.CouponDiscountPercent && req.DiscountValue > 100 {
		return nil, domain.ErrCouponInvalid
	}
	if req.PerUserLimit == 0 {
		req.PerUserLimit = 1
	}
	req.CouponType = strings.ToLower(strings.TrimSpace(req.CouponType))
	req.ScopeType = strings.ToLower(strings.TrimSpace(req.ScopeType))
	if ownerType == model.CouponOwnerPlatform {
		req.CouponType = model.CouponTypePlatform
		if req.ScopeType == "" {
			req.ScopeType = model.CouponScopeAll
		}
	} else {
		if req.CouponType == "" {
			req.CouponType = model.CouponTypeShop
		}
		switch req.CouponType {
		case model.CouponTypeShop:
			req.ScopeType = model.CouponScopeAll
		case model.CouponTypeProduct:
			req.ScopeType = model.CouponScopeProducts
		default:
			return nil, domain.ErrCouponInvalid
		}
	}
	if req.ScopeType != model.CouponScopeAll &&
		req.ScopeType != model.CouponScopeProducts {
		return nil, domain.ErrCouponInvalid
	}
	productIDs, err := parseCouponProductIDs(req.ProductIDs)
	if err != nil {
		return nil, err
	}
	if req.ScopeType == model.CouponScopeProducts {
		if len(productIDs) == 0 || u.products == nil {
			return nil, domain.ErrCouponInvalid
		}
		products, err := u.products.FindByIDs(ctx, productIDs)
		if err != nil {
			return nil, err
		}
		if len(products) != len(productIDs) {
			return nil, domain.ErrCouponInvalid
		}
		if ownerType == model.CouponOwnerSeller {
			for _, product := range products {
				if ownerID == nil || product.SellerID != *ownerID {
					return nil, domain.ErrForbidden
				}
			}
		}
	} else {
		productIDs = []model.ID{}
	}
	req.Visibility = strings.ToLower(strings.TrimSpace(req.Visibility))
	if req.Visibility == "" {
		req.Visibility = model.CouponVisibilityPublic
	}
	if req.Visibility != model.CouponVisibilityPublic &&
		req.Visibility != model.CouponVisibilityCodeOnly &&
		(ownerType != model.CouponOwnerSeller ||
			req.Visibility != model.CouponVisibilityFollowers) {
		return nil, domain.ErrCouponInvalid
	}
	req.Status = strings.ToLower(strings.TrimSpace(req.Status))
	now := time.Now().UTC()
	if req.Status == "" {
		switch {
		case !req.Active:
			req.Status = model.CouponStatusDraft
		case req.StartsAt.After(now):
			req.Status = model.CouponStatusScheduled
		default:
			req.Status = model.CouponStatusActive
		}
	}
	if req.Status == model.CouponStatusActive && req.StartsAt.After(now) {
		req.Status = model.CouponStatusScheduled
	}
	switch req.Status {
	case model.CouponStatusDraft, model.CouponStatusScheduled,
		model.CouponStatusActive, model.CouponStatusPaused:
	default:
		return nil, domain.ErrCouponInvalid
	}
	active := req.Status == model.CouponStatusActive ||
		req.Status == model.CouponStatusScheduled
	fundedBy := model.CouponFundedByPlatform
	stackingGroup := model.CouponStackingGroupPlatform
	if ownerType == model.CouponOwnerSeller {
		fundedBy = model.CouponFundedBySeller
		stackingGroup = model.CouponStackingGroupSeller
	}
	coupon := &model.Coupon{
		Code: req.Code, Description: req.Description,
		OwnerType: ownerType, OwnerID: ownerID,
		CouponType: req.CouponType, ScopeType: req.ScopeType,
		ProductIDs: productIDs, FundedBy: fundedBy,
		StackingGroup: stackingGroup,
		Status:        req.Status, Visibility: req.Visibility,
		DiscountType: req.DiscountType, DiscountValue: req.DiscountValue,
		MaxDiscountSatang: req.MaxDiscountSatang, MinSpendSatang: req.MinSpendSatang,
		MaxUses: req.MaxUses, PerUserLimit: req.PerUserLimit,
		BudgetSatang: req.BudgetSatang, Active: active,
		StartsAt: req.StartsAt.UTC(), EndsAt: req.EndsAt.UTC(),
	}
	return coupon, nil
}

func (u *CouponUsecase) List(
	ctx context.Context,
	page, limit int,
) ([]model.Coupon, model.PageMeta, error) {
	return u.coupons.List(ctx, page, limit)
}

func (u *CouponUsecase) ListSeller(
	ctx context.Context,
	sellerID model.ID,
	page, limit int,
) ([]model.Coupon, model.PageMeta, error) {
	return u.coupons.ListByOwner(
		ctx, model.CouponOwnerSeller, sellerID, page, limit,
	)
}

func (u *CouponUsecase) UpdateStatus(
	ctx context.Context,
	couponID model.ID,
	status string,
) (*model.Coupon, error) {
	return u.updateStatus(ctx, couponID, nil, status)
}

func (u *CouponUsecase) UpdateSellerStatus(
	ctx context.Context,
	sellerID, couponID model.ID,
	status string,
) (*model.Coupon, error) {
	return u.updateStatus(ctx, couponID, &sellerID, status)
}

func (u *CouponUsecase) updateStatus(
	ctx context.Context,
	couponID model.ID,
	ownerID *model.ID,
	status string,
) (*model.Coupon, error) {
	status = strings.ToLower(strings.TrimSpace(status))
	switch status {
	case model.CouponStatusDraft, model.CouponStatusScheduled,
		model.CouponStatusActive, model.CouponStatusPaused:
	default:
		return nil, domain.ErrCouponInvalid
	}
	coupon, err := u.coupons.FindByID(ctx, couponID)
	if err != nil {
		return nil, err
	}
	if coupon == nil ||
		(ownerID != nil &&
			(coupon.OwnerType != model.CouponOwnerSeller ||
				coupon.OwnerID == nil ||
				*coupon.OwnerID != *ownerID)) {
		return nil, domain.ErrNotFound
	}
	now := time.Now().UTC()
	if status == model.CouponStatusActive ||
		status == model.CouponStatusScheduled {
		if !coupon.EndsAt.After(now) {
			return nil, domain.ErrCouponInvalid
		}
		if coupon.StartsAt.After(now) {
			status = model.CouponStatusScheduled
		} else {
			status = model.CouponStatusActive
		}
	}
	active := status == model.CouponStatusActive ||
		status == model.CouponStatusScheduled
	wasActive := coupon.Active
	var updated *model.Coupon
	write := func(writeCtx context.Context) error {
		var updateErr error
		updated, updateErr = u.coupons.UpdateStatus(
			writeCtx, couponID, ownerID, status, active,
		)
		if updateErr != nil {
			return updateErr
		}
		if updated == nil {
			return domain.ErrNotFound
		}
		shouldNotify := !wasActive && updated.Active &&
			updated.OwnerType == model.CouponOwnerSeller &&
			updated.OwnerID != nil &&
			updated.Visibility != model.CouponVisibilityCodeOnly &&
			u.outbox != nil
		if !shouldNotify {
			return nil
		}
		revision := fmt.Sprintf("activated-%d", updated.UpdatedAt.UnixNano())
		return u.enqueueVoucher(writeCtx, updated, revision)
	}
	if u.tx != nil {
		err = u.tx.WithinTransaction(ctx, write)
	} else {
		err = write(ctx)
	}
	if err != nil {
		return nil, err
	}
	return updated, nil
}

func (u *CouponUsecase) enqueueVoucher(
	ctx context.Context,
	coupon *model.Coupon,
	revision string,
) error {
	return u.outbox.Enqueue(ctx, &model.NotificationOutboxEvent{
		EventKey: "voucher:" + coupon.ID.Hex() + ":" + revision,
		SellerID: *coupon.OwnerID,
		Type:     model.NotificationTypeVoucher,
		Title:    "New shop voucher",
		Body:     coupon.Description,
		Data: map[string]string{
			"seller_id":   coupon.OwnerID.Hex(),
			"coupon_id":   coupon.ID.Hex(),
			"coupon_code": coupon.Code,
		},
		AvailableAt: coupon.StartsAt,
	})
}

func (u *CouponUsecase) Quote(
	ctx context.Context,
	userID model.ID,
	code string,
	subtotalSatang int64,
) (*model.CouponQuote, error) {
	lines := []model.CouponLine{{SubtotalSatang: subtotalSatang}}
	return u.quoteLines(ctx, userID, code, lines)
}

func (u *CouponUsecase) QuoteRequest(
	ctx context.Context,
	userID model.ID,
	req model.CouponQuoteRequest,
) (*model.CouponQuote, error) {
	if len(req.Lines) == 0 {
		return u.Quote(ctx, userID, req.Code, req.SubtotalSatang)
	}
	lines, err := u.serverPricedCouponLines(ctx, req.Lines)
	if err != nil {
		return nil, err
	}
	return u.quoteLines(ctx, userID, req.Code, lines)
}

func (u *CouponUsecase) QuoteStackRequest(
	ctx context.Context,
	userID model.ID,
	req model.CouponStackQuoteRequest,
) (*model.CouponStackQuote, error) {
	if len(req.Lines) == 0 {
		return nil, domain.ErrCouponInvalid
	}
	lines, err := u.serverPricedCouponLines(ctx, req.Lines)
	if err != nil {
		return nil, err
	}
	return u.QuoteStack(ctx, userID, req.CouponSelection, lines)
}

func (u *CouponUsecase) QuoteStack(
	ctx context.Context,
	userID model.ID,
	selection model.CouponSelection,
	lines []model.CouponLine,
) (*model.CouponStackQuote, error) {
	return u.couponStack(ctx, userID, selection, "", lines, false)
}

func (u *CouponUsecase) ReserveStack(
	ctx context.Context,
	userID model.ID,
	selection model.CouponSelection,
	checkoutKey string,
	lines []model.CouponLine,
) (*model.CouponStackQuote, error) {
	if strings.TrimSpace(checkoutKey) == "" {
		return nil, domain.ErrCouponInvalid
	}
	return u.couponStack(ctx, userID, selection, checkoutKey, lines, true)
}

type selectedCouponCode struct {
	code          string
	expectedOwner string
	expectedGroup string
}

func (u *CouponUsecase) couponStack(
	ctx context.Context,
	userID model.ID,
	selection model.CouponSelection,
	checkoutKey string,
	lines []model.CouponLine,
	reserve bool,
) (*model.CouponStackQuote, error) {
	selection, err := canonicalCouponSelection(selection)
	if err != nil {
		return nil, err
	}
	subtotal := couponLinesTotal(lines)
	if subtotal <= 0 {
		return nil, domain.ErrCouponInvalid
	}
	codes := selectedCouponCodes(selection)
	if len(codes) == 0 {
		return &model.CouponStackQuote{
			Applications:   []model.CouponQuote{},
			SubtotalSatang: subtotal,
			TotalSatang:    subtotal,
		}, nil
	}
	remainingLines := append([]model.CouponLine(nil), lines...)
	applications := make([]model.CouponQuote, 0, len(codes))
	seenCoupons := make(map[model.ID]bool, len(codes))
	var sellerDiscount int64
	var platformDiscount int64
	for _, selected := range codes {
		coupon, eligibleSubtotal, discount, err := u.validCoupon(
			ctx, userID, selected.code, remainingLines,
		)
		if err != nil {
			return nil, err
		}
		if selected.expectedOwner != "" &&
			(coupon.OwnerType != selected.expectedOwner ||
				couponStackingGroup(coupon) != selected.expectedGroup) {
			return nil, domain.ErrCouponInvalid
		}
		if seenCoupons[coupon.ID] {
			return nil, domain.ErrCouponInvalid
		}
		seenCoupons[coupon.ID] = true
		if reserve {
			if err := u.coupons.Reserve(
				ctx, coupon, userID, checkoutKey, discount,
			); err != nil {
				return nil, err
			}
		}
		quote := couponQuote(
			coupon,
			couponLinesTotal(remainingLines),
			eligibleSubtotal,
			discount,
		)
		applications = append(applications, *quote)
		remainingLines = allocateCouponLineDiscount(
			remainingLines, coupon, discount,
		)
		if coupon.OwnerType == model.CouponOwnerSeller {
			sellerDiscount += discount
		} else {
			platformDiscount += discount
		}
	}
	totalDiscount := sellerDiscount + platformDiscount
	return &model.CouponStackQuote{
		Applications:           applications,
		SubtotalSatang:         subtotal,
		SellerDiscountSatang:   sellerDiscount,
		PlatformDiscountSatang: platformDiscount,
		TotalDiscountSatang:    totalDiscount,
		TotalSatang:            subtotal - totalDiscount,
	}, nil
}

func canonicalCouponSelection(
	selection model.CouponSelection,
) (model.CouponSelection, error) {
	selection.LegacyCode = strings.ToUpper(strings.TrimSpace(
		selection.LegacyCode,
	))
	selection.SellerCode = strings.ToUpper(strings.TrimSpace(
		selection.SellerCode,
	))
	selection.PlatformCode = strings.ToUpper(strings.TrimSpace(
		selection.PlatformCode,
	))
	if selection.LegacyCode != "" &&
		(selection.SellerCode != "" || selection.PlatformCode != "") {
		return model.CouponSelection{}, domain.ErrCouponInvalid
	}
	if selection.SellerCode != "" &&
		selection.SellerCode == selection.PlatformCode {
		return model.CouponSelection{}, domain.ErrCouponInvalid
	}
	return selection, nil
}

func selectedCouponCodes(
	selection model.CouponSelection,
) []selectedCouponCode {
	if selection.LegacyCode != "" {
		return []selectedCouponCode{{code: selection.LegacyCode}}
	}
	selected := make([]selectedCouponCode, 0, 2)
	if selection.SellerCode != "" {
		selected = append(selected, selectedCouponCode{
			code:          selection.SellerCode,
			expectedOwner: model.CouponOwnerSeller,
			expectedGroup: model.CouponStackingGroupSeller,
		})
	}
	if selection.PlatformCode != "" {
		selected = append(selected, selectedCouponCode{
			code:          selection.PlatformCode,
			expectedOwner: model.CouponOwnerPlatform,
			expectedGroup: model.CouponStackingGroupPlatform,
		})
	}
	return selected
}

func (u *CouponUsecase) quoteLines(
	ctx context.Context,
	userID model.ID,
	code string,
	lines []model.CouponLine,
) (*model.CouponQuote, error) {
	coupon, eligibleSubtotal, discount, err := u.validCoupon(
		ctx, userID, code, lines,
	)
	if err != nil {
		return nil, err
	}
	return couponQuote(
		coupon, couponLinesTotal(lines), eligibleSubtotal, discount,
	), nil
}

func (u *CouponUsecase) serverPricedCouponLines(
	ctx context.Context,
	requests []model.CouponQuoteLineRequest,
) ([]model.CouponLine, error) {
	if u.products == nil || len(requests) == 0 || len(requests) > 100 {
		return nil, domain.ErrCouponInvalid
	}
	productIDs := make([]model.ID, 0, len(requests))
	seenProducts := make(map[model.ID]bool, len(requests))
	seenLines := make(map[string]bool, len(requests))
	type parsedLine struct {
		productID model.ID
		variantID string
		quantity  int
	}
	parsed := make([]parsedLine, 0, len(requests))
	for _, request := range requests {
		productID, err := model.IDFromHex(strings.TrimSpace(request.ProductID))
		variantID := strings.TrimSpace(request.VariantID)
		if err != nil || request.Quantity < 1 || request.Quantity > 99 {
			return nil, domain.ErrProductUnavailable
		}
		lineKey := productID.Hex() + ":" + variantID
		if seenLines[lineKey] {
			return nil, domain.ErrCouponInvalid
		}
		seenLines[lineKey] = true
		parsed = append(parsed, parsedLine{
			productID: productID,
			variantID: variantID,
			quantity:  request.Quantity,
		})
		if !seenProducts[productID] {
			seenProducts[productID] = true
			productIDs = append(productIDs, productID)
		}
	}
	products, err := u.products.FindByIDs(ctx, productIDs)
	if err != nil {
		return nil, err
	}
	byID := make(map[model.ID]*model.Product, len(products))
	for index := range products {
		byID[products[index].ID] = &products[index]
	}
	lines := make([]model.CouponLine, 0, len(parsed))
	for _, request := range parsed {
		product := byID[request.productID]
		if product == nil {
			return nil, domain.ErrProductUnavailable
		}
		if err := ensureRequestedStock(
			product, request.variantID, request.quantity,
		); err != nil {
			return nil, err
		}
		priceSatang, _, _, err := cartItemPrice(product, request.variantID)
		if err != nil {
			return nil, err
		}
		lines = append(lines, model.CouponLine{
			ProductID:      product.ID,
			SellerID:       product.SellerID,
			SubtotalSatang: priceSatang * int64(request.quantity),
		})
	}
	return lines, nil
}

func (u *CouponUsecase) Reserve(
	ctx context.Context,
	userID model.ID,
	code, checkoutKey string,
	lines []model.CouponLine,
) (*model.CouponQuote, error) {
	coupon, eligibleSubtotal, discount, err := u.validCoupon(
		ctx, userID, code, lines,
	)
	if err != nil {
		return nil, err
	}
	if err := u.coupons.Reserve(
		ctx, coupon, userID, checkoutKey, discount,
	); err != nil {
		return nil, err
	}
	return couponQuote(
		coupon, couponLinesTotal(lines), eligibleSubtotal, discount,
	), nil
}

func (u *CouponUsecase) validCoupon(
	ctx context.Context,
	userID model.ID,
	code string,
	lines []model.CouponLine,
) (*model.Coupon, int64, int64, error) {
	code = strings.ToUpper(strings.TrimSpace(code))
	subtotalSatang := couponLinesTotal(lines)
	if code == "" || subtotalSatang <= 0 {
		return nil, 0, 0, domain.ErrCouponInvalid
	}
	coupon, err := u.coupons.FindByCode(ctx, code)
	if err != nil {
		return nil, 0, 0, err
	}
	now := time.Now().UTC()
	if coupon == nil || !couponIsUsable(coupon) ||
		now.Before(coupon.StartsAt) || !now.Before(coupon.EndsAt) ||
		(coupon.MaxUses > 0 &&
			coupon.UsedCount+coupon.ReservedCount >= coupon.MaxUses) {
		return nil, 0, 0, domain.ErrCouponInvalid
	}
	if coupon.Visibility == model.CouponVisibilityFollowers {
		allowed, err := u.coupons.HasFollowReward(ctx, userID, coupon.ID)
		if err != nil {
			return nil, 0, 0, err
		}
		if !allowed {
			return nil, 0, 0, domain.ErrCouponInvalid
		}
	}
	eligibleSubtotal := eligibleCouponSubtotal(coupon, lines)
	if eligibleSubtotal < coupon.MinSpendSatang || eligibleSubtotal <= 0 {
		return nil, 0, 0, domain.ErrCouponInvalid
	}
	usageCount, err := u.coupons.UsageCount(ctx, coupon.ID, userID)
	if err != nil {
		return nil, 0, 0, err
	}
	perUserLimit := coupon.PerUserLimit
	if perUserLimit <= 0 {
		perUserLimit = 1
	}
	if usageCount >= perUserLimit {
		return nil, 0, 0, domain.ErrCouponUsed
	}
	discount := coupon.DiscountValue
	if coupon.DiscountType == model.CouponDiscountPercent {
		discount = int64(math.Floor(
			float64(eligibleSubtotal) *
				float64(coupon.DiscountValue) / 100,
		))
	}
	if coupon.MaxDiscountSatang > 0 && discount > coupon.MaxDiscountSatang {
		discount = coupon.MaxDiscountSatang
	}
	// The current payment boundary always prepares a PaymentIntent, so keep a
	// minimum charge of one satang until free-order fulfilment is introduced.
	if coupon.BudgetSatang > 0 &&
		coupon.RedeemedBudgetSatang+
			coupon.ReservedBudgetSatang+discount > coupon.BudgetSatang {
		return nil, 0, 0, domain.ErrCouponUsed
	}
	if discount >= eligibleSubtotal {
		discount = eligibleSubtotal
	}
	if discount >= subtotalSatang {
		discount = subtotalSatang - 1
	}
	if discount <= 0 {
		return nil, 0, 0, domain.ErrCouponInvalid
	}
	return coupon, eligibleSubtotal, discount, nil
}

func couponIsUsable(coupon *model.Coupon) bool {
	if coupon.Status == "" {
		return coupon.Active
	}
	return coupon.Active &&
		(coupon.Status == model.CouponStatusActive ||
			coupon.Status == model.CouponStatusScheduled)
}

func eligibleCouponSubtotal(
	coupon *model.Coupon,
	lines []model.CouponLine,
) int64 {
	productIDs := make(map[model.ID]bool, len(coupon.ProductIDs))
	for _, productID := range coupon.ProductIDs {
		productIDs[productID] = true
	}
	var total int64
	for _, line := range lines {
		if line.SubtotalSatang <= 0 {
			continue
		}
		if coupon.OwnerType == model.CouponOwnerSeller {
			if coupon.OwnerID == nil || line.SellerID != *coupon.OwnerID {
				continue
			}
		}
		if coupon.ScopeType == model.CouponScopeProducts &&
			!productIDs[line.ProductID] {
			continue
		}
		total += line.SubtotalSatang
	}
	return total
}

func allocateCouponLineDiscount(
	lines []model.CouponLine,
	coupon *model.Coupon,
	discountSatang int64,
) []model.CouponLine {
	next := append([]model.CouponLine(nil), lines...)
	eligibleIndexes := make([]int, 0, len(next))
	var eligibleTotal int64
	for i := range next {
		if !couponLineIsEligible(coupon, next[i]) {
			continue
		}
		eligibleIndexes = append(eligibleIndexes, i)
		eligibleTotal += next[i].SubtotalSatang
	}
	if eligibleTotal <= 0 || discountSatang <= 0 {
		return next
	}
	remaining := discountSatang
	remainingEligible := eligibleTotal
	for position, index := range eligibleIndexes {
		allocated := remaining
		if position < len(eligibleIndexes)-1 {
			allocated = next[index].SubtotalSatang *
				remaining / remainingEligible
		}
		if allocated > next[index].SubtotalSatang {
			allocated = next[index].SubtotalSatang
		}
		next[index].SubtotalSatang -= allocated
		remaining -= allocated
		remainingEligible -= next[index].SubtotalSatang + allocated
	}
	return next
}

func couponLineIsEligible(
	coupon *model.Coupon,
	line model.CouponLine,
) bool {
	if line.SubtotalSatang <= 0 {
		return false
	}
	if coupon.OwnerType == model.CouponOwnerSeller &&
		(coupon.OwnerID == nil || line.SellerID != *coupon.OwnerID) {
		return false
	}
	if coupon.ScopeType != model.CouponScopeProducts {
		return true
	}
	for _, productID := range coupon.ProductIDs {
		if line.ProductID == productID {
			return true
		}
	}
	return false
}

func couponLinesTotal(lines []model.CouponLine) int64 {
	var total int64
	for _, line := range lines {
		if line.SubtotalSatang > 0 {
			total += line.SubtotalSatang
		}
	}
	return total
}

func couponQuote(
	coupon *model.Coupon,
	subtotalSatang, eligibleSubtotal, discount int64,
) *model.CouponQuote {
	productIDs := coupon.ProductIDs
	if productIDs == nil {
		productIDs = []model.ID{}
	}
	return &model.CouponQuote{
		CouponID: coupon.ID, Code: coupon.Code,
		OwnerType: coupon.OwnerType, OwnerID: coupon.OwnerID,
		CouponType: coupon.CouponType, FundedBy: coupon.FundedBy,
		StackingGroup: couponStackingGroup(coupon),
		ProductIDs:    productIDs, SubtotalSatang: subtotalSatang,
		EligibleSubtotalSatang: eligibleSubtotal,
		DiscountSatang:         discount, TotalSatang: subtotalSatang - discount,
	}
}

func couponStackingGroup(coupon *model.Coupon) string {
	if coupon.StackingGroup != "" {
		return coupon.StackingGroup
	}
	if coupon.OwnerType == model.CouponOwnerSeller {
		return model.CouponStackingGroupSeller
	}
	return model.CouponStackingGroupPlatform
}

func parseCouponProductIDs(raw []string) ([]model.ID, error) {
	if raw == nil {
		return []model.ID{}, nil
	}
	seen := make(map[model.ID]bool, len(raw))
	ids := make([]model.ID, 0, len(raw))
	for _, value := range raw {
		id, err := model.IDFromHex(strings.TrimSpace(value))
		if err != nil || seen[id] {
			return nil, domain.ErrCouponInvalid
		}
		seen[id] = true
		ids = append(ids, id)
	}
	return ids, nil
}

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

type SupportUsecase struct {
	tickets       domain.SupportRepository
	notifications domain.NotificationRepository
}

func NewSupportUsecase(
	tickets domain.SupportRepository,
	notifications domain.NotificationRepository,
) *SupportUsecase {
	return &SupportUsecase{tickets: tickets, notifications: notifications}
}

func (u *SupportUsecase) Create(
	ctx context.Context,
	customerID model.ID,
	req model.CreateSupportTicketRequest,
) (*model.SupportTicket, error) {
	req.Subject = strings.TrimSpace(req.Subject)
	req.Category = strings.TrimSpace(req.Category)
	req.Message = strings.TrimSpace(req.Message)
	if len(req.Subject) < 5 || len(req.Subject) > 160 ||
		len(req.Message) < 10 || len(req.Message) > 4_000 ||
		!allowedSupportCategory(req.Category) {
		return nil, domain.ErrInvalidTicketStatus
	}
	now := time.Now().UTC()
	ticket := &model.SupportTicket{
		CustomerID: customerID, Subject: req.Subject, Category: req.Category,
		Status: model.TicketStatusOpen, Priority: "normal",
		Messages: []model.SupportMessage{{
			ID: model.NewID(), AuthorID: customerID,
			AuthorRole: "customer", Body: req.Message, CreatedAt: now,
		}},
	}
	if err := u.tickets.Create(ctx, ticket); err != nil {
		return nil, err
	}
	return ticket, nil
}

func allowedSupportCategory(category string) bool {
	switch category {
	case "order", "payment", "product", "account", "other":
		return true
	default:
		return false
	}
}

func (u *SupportUsecase) CustomerTickets(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) ([]model.SupportTicket, model.PageMeta, error) {
	return u.tickets.PageByCustomer(ctx, customerID, page)
}

func (u *SupportUsecase) CustomerReply(
	ctx context.Context,
	customerID, ticketID model.ID,
	body string,
) error {
	ticket, err := u.tickets.FindByID(ctx, ticketID)
	if err != nil {
		return err
	}
	if ticket == nil {
		return domain.ErrNotFound
	}
	if ticket.CustomerID != customerID {
		return domain.ErrForbidden
	}
	return u.addMessage(ctx, ticketID, customerID, "customer", body)
}

func (u *SupportUsecase) AdminTickets(
	ctx context.Context,
	status string,
	page, limit int,
) ([]model.SupportTicket, model.PageMeta, error) {
	return u.tickets.FindAll(ctx, strings.TrimSpace(status), page, limit)
}

func (u *SupportUsecase) AdminReply(
	ctx context.Context,
	adminID, ticketID model.ID,
	body string,
) error {
	ticket, err := u.tickets.FindByID(ctx, ticketID)
	if err != nil {
		return err
	}
	if ticket == nil {
		return domain.ErrNotFound
	}
	if err := u.addMessage(ctx, ticketID, adminID, "admin", body); err != nil {
		return err
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: ticket.CustomerID, Type: model.NotificationTypeSupport,
		Title: "Support replied", Body: "A support agent replied to your ticket.",
		Data: map[string]string{"ticket_id": ticket.ID.Hex()},
	}})
}

func (u *SupportUsecase) addMessage(
	ctx context.Context,
	ticketID, authorID model.ID,
	role, body string,
) error {
	body = strings.TrimSpace(body)
	if len(body) < 1 || len(body) > 4_000 {
		return domain.ErrInvalidTicketStatus
	}
	updated, err := u.tickets.AddMessage(ctx, ticketID, model.SupportMessage{
		ID: model.NewID(), AuthorID: authorID, AuthorRole: role,
		Body: body, CreatedAt: time.Now().UTC(),
	})
	if err != nil {
		return err
	}
	if !updated {
		return domain.ErrInvalidTicketStatus
	}
	return nil
}

func (u *SupportUsecase) UpdateStatus(
	ctx context.Context,
	ticketID model.ID,
	req model.SupportStatusRequest,
) error {
	if !allowedTicketStatus(req.Status) ||
		(req.Priority != "low" && req.Priority != "normal" && req.Priority != "high" && req.Priority != "urgent") {
		return domain.ErrInvalidTicketStatus
	}
	ticket, err := u.tickets.FindByID(ctx, ticketID)
	if err != nil {
		return err
	}
	if ticket == nil {
		return domain.ErrNotFound
	}
	updated, err := u.tickets.UpdateStatus(ctx, ticketID, req.Status, req.Priority)
	if err != nil {
		return err
	}
	if !updated {
		return domain.ErrNotFound
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: ticket.CustomerID, Type: model.NotificationTypeSupport,
		Title: "Support ticket updated", Body: "Your support ticket status changed to " + req.Status + ".",
		Data: map[string]string{"ticket_id": ticket.ID.Hex(), "status": req.Status},
	}})
}

func allowedTicketStatus(status string) bool {
	switch status {
	case model.TicketStatusOpen, model.TicketStatusInProgress,
		model.TicketStatusResolved, model.TicketStatusClosed:
		return true
	default:
		return false
	}
}

type RefundUsecase struct {
	refunds       domain.RefundRepository
	orders        domain.OrderRepository
	notifications domain.NotificationRepository
	gateway       domain.RefundGateway
	reversals     refundRecorder
}

type refundRecorder interface {
	RecordRefund(ctx context.Context, orderID model.ID) error
}

// WithPayouts books each completed refund as a seller ledger reversal.
func (u *RefundUsecase) WithPayouts(reversals refundRecorder) *RefundUsecase {
	u.reversals = reversals
	return u
}

func NewRefundUsecase(
	refunds domain.RefundRepository,
	orders domain.OrderRepository,
	notifications domain.NotificationRepository,
) *RefundUsecase {
	return &RefundUsecase{
		refunds: refunds, orders: orders, notifications: notifications,
	}
}

func (u *RefundUsecase) WithProvider(gateway domain.RefundGateway) *RefundUsecase {
	u.gateway = gateway
	return u
}

func (u *RefundUsecase) Create(
	ctx context.Context,
	customerID, orderID model.ID,
	reason string,
) (*model.RefundRequest, error) {
	reason = strings.TrimSpace(reason)
	if len(reason) < 20 || len(reason) > 2_000 {
		return nil, domain.ErrRefundIneligible
	}
	order, err := u.orders.FindByCustomerAndID(ctx, customerID, orderID)
	if err != nil {
		return nil, err
	}
	if order == nil {
		return nil, domain.ErrNotFound
	}
	now := time.Now().UTC()
	if order.Status != model.OrderStatusDelivered || order.DeliveredAt == nil ||
		now.Sub(order.DeliveredAt.UTC()) > 30*24*time.Hour {
		return nil, domain.ErrRefundIneligible
	}
	return u.open(ctx, order, reason, order.TotalSatang, 0)
}

// CreateForReturn opens the refund request that ends a refund return the
// shop has received, for amountSatang (the order total, or a partial
// return's items less their share of discounts; itemsSatang is then their
// value before discounts, else 0), through the same checks, risk score
// and admin review as a customer's own request.
func (u *RefundUsecase) CreateForReturn(
	ctx context.Context,
	order *model.Order,
	reason string,
	amountSatang, itemsSatang int64,
) (*model.RefundRequest, error) {
	return u.open(ctx, order, reason, amountSatang, itemsSatang)
}

func (u *RefundUsecase) open(
	ctx context.Context,
	order *model.Order,
	reason string,
	amountSatang, itemsSatang int64,
) (*model.RefundRequest, error) {
	orderID, customerID := order.ID, order.CustomerID
	now := time.Now().UTC()
	if order.PaymentStatus != model.PaymentStatusPaid ||
		order.PaymentProvider == "" || order.PaymentReference == "" ||
		order.TotalSatang < 1 || amountSatang < 1 || amountSatang > order.TotalSatang {
		return nil, domain.ErrRefundIneligible
	}
	existing, err := u.refunds.FindByOrder(ctx, orderID)
	if err != nil {
		return nil, err
	}
	if existing != nil {
		return nil, domain.ErrRefundExists
	}
	since := now.Add(-90 * 24 * time.Hour)
	priorRefunds, err := u.refunds.CountByCustomer(ctx, customerID, since)
	if err != nil {
		return nil, err
	}
	deliveredOrders, err := u.orders.CountDeliveredByCustomer(ctx, customerID, since)
	if err != nil {
		return nil, err
	}
	score, signals := refundRisk(priorRefunds, deliveredOrders, amountSatang)
	status := model.RefundStatusPending
	if score >= 50 {
		status = model.RefundStatusManualReview
	}
	request := &model.RefundRequest{
		OrderID: orderID, CustomerID: customerID, Reason: reason,
		Status: status, RiskScore: score, RiskSignals: signals,
		AmountSatang: amountSatang, ItemsSatang: itemsSatang, Currency: "thb",
		PaymentProvider:  order.PaymentProvider,
		PaymentReference: order.PaymentReference,
	}
	if err := u.refunds.Create(ctx, request); err != nil {
		return nil, err
	}
	return request, nil
}

func refundRisk(priorRefunds, deliveredOrders int64, totalSatang int64) (int, []string) {
	score := 0
	signals := []string{}
	if priorRefunds >= 2 {
		score += 30
		signals = append(signals, "repeat_refund_requests")
	}
	if deliveredOrders >= 2 && priorRefunds*2 >= deliveredOrders {
		score += 35
		signals = append(signals, "high_refund_request_ratio")
	}
	if totalSatang >= 10_000_000 {
		score += 20
		signals = append(signals, "high_value_order")
	}
	if score > 100 {
		score = 100
	}
	return score, signals
}

func (u *RefundUsecase) CustomerRequests(
	ctx context.Context,
	customerID model.ID,
	page model.PageRequest,
) ([]model.RefundRequest, model.PageMeta, error) {
	return u.refunds.PageByCustomer(ctx, customerID, page)
}

func (u *RefundUsecase) AdminRequests(
	ctx context.Context,
	status string,
	page, limit int,
) ([]model.RefundRequest, model.PageMeta, error) {
	return u.refunds.FindAll(ctx, strings.TrimSpace(status), page, limit)
}

// RequestProviderReconciliation schedules a status lookup for an existing
// provider refund. It deliberately never calls CreateRefund, preventing an
// operator retry from issuing a second financial refund.
func (u *RefundUsecase) RequestProviderReconciliation(
	ctx context.Context,
	id model.ID,
) error {
	request, err := u.refunds.FindByID(ctx, id)
	if err != nil {
		return err
	}
	if request == nil {
		return domain.ErrNotFound
	}
	if request.Status != model.RefundStatusApprovedPendingProvider ||
		request.ProviderRefundID == "" {
		return domain.ErrInvalidRefundStatus
	}
	updated, err := u.refunds.RequestProviderReconciliation(ctx, id, time.Now().UTC())
	if err != nil {
		return fmt.Errorf("request provider refund reconciliation: %w", err)
	}
	if !updated {
		return domain.ErrInvalidRefundStatus
	}
	return nil
}

func (u *RefundUsecase) Resolve(
	ctx context.Context,
	id model.ID,
	req model.ResolveRefundRequest,
) error {
	req.Status = strings.TrimSpace(req.Status)
	req.Resolution = strings.TrimSpace(req.Resolution)
	if (req.Status != model.RefundStatusApprovedPendingProvider &&
		req.Status != model.RefundStatusRejected) ||
		len(req.Resolution) < 5 || len(req.Resolution) > 2_000 {
		return domain.ErrInvalidRefundStatus
	}
	request, err := u.refunds.FindByID(ctx, id)
	if err != nil {
		return err
	}
	if request == nil {
		return domain.ErrNotFound
	}
	if req.Status == model.RefundStatusRejected {
		updated, err := u.refunds.TransitionStatus(
			ctx,
			id,
			[]string{model.RefundStatusPending, model.RefundStatusManualReview},
			model.RefundStatusRejected,
			req.Resolution,
		)
		if err != nil {
			return fmt.Errorf("reject refund request: %w", err)
		}
		if !updated {
			return domain.ErrInvalidRefundStatus
		}
		return u.notifyRefund(ctx, request, model.RefundStatusRejected)
	}
	if u.gateway == nil {
		return domain.ErrRefundProviderUnavailable
	}
	claimed := false
	if request.Status == model.RefundStatusPending ||
		request.Status == model.RefundStatusManualReview {
		claimed, err = u.refunds.TransitionStatus(
			ctx,
			id,
			[]string{model.RefundStatusPending, model.RefundStatusManualReview},
			model.RefundStatusApprovedPendingProvider,
			req.Resolution,
		)
		if err != nil {
			return fmt.Errorf("approve refund request: %w", err)
		}
		if !claimed {
			return domain.ErrInvalidRefundStatus
		}
	} else if request.Status != model.RefundStatusApprovedPendingProvider ||
		request.ProviderRefundID != "" {
		return domain.ErrInvalidRefundStatus
	}

	result, err := u.gateway.CreateRefund(
		ctx,
		request.PaymentReference,
		request.AmountSatang,
		request.ID.Hex(),
		"refund:"+request.ID.Hex(),
	)
	if err != nil {
		return fmt.Errorf("submit refund to provider: %w", err)
	}
	if result == nil || result.Reference == "" ||
		result.AmountSatang != request.AmountSatang ||
		strings.ToLower(result.Currency) != request.Currency {
		return domain.ErrRefundProviderMismatch
	}
	now := time.Now().UTC()
	updated, err := u.refunds.SetProviderState(
		ctx,
		id,
		u.gateway.Provider(),
		result.Reference,
		result.Status,
		result.FailureReason,
		now,
	)
	if err != nil {
		return fmt.Errorf("store provider refund: %w", err)
	}
	if !updated {
		return domain.ErrInvalidRefundStatus
	}
	if claimed {
		return u.notifyRefund(ctx, request, model.RefundStatusApprovedPendingProvider)
	}
	return nil
}

func (u *RefundUsecase) ReconcileProviderRefund(
	ctx context.Context,
	event domain.RefundEvent,
) error {
	requestID, err := model.IDFromHex(event.RefundRequestID)
	if err != nil || event.Reference == "" {
		return domain.ErrRefundProviderMismatch
	}
	request, err := u.refunds.FindByID(ctx, requestID)
	if err != nil {
		return fmt.Errorf("find refund request for provider event: %w", err)
	}
	if request == nil {
		return domain.ErrNotFound
	}
	if request.PaymentReference != event.PaymentReference ||
		request.AmountSatang != event.AmountSatang ||
		request.Currency != strings.ToLower(event.Currency) ||
		(request.ProviderRefundID != "" && request.ProviderRefundID != event.Reference) {
		return domain.ErrRefundProviderMismatch
	}
	// Provider delivery is not ordered. Once a refund is terminal, accept later
	// events for the same immutable provider identity without regressing state.
	if request.Status == model.RefundStatusCompleted ||
		request.Status == model.RefundStatusProviderFailed {
		return nil
	}
	now := time.Now().UTC()
	stored, err := u.refunds.SetProviderState(
		ctx,
		request.ID,
		request.PaymentProvider,
		event.Reference,
		event.Status,
		event.FailureReason,
		now,
	)
	if err != nil {
		return fmt.Errorf("store refund provider event: %w", err)
	}
	if !stored {
		return domain.ErrInvalidRefundStatus
	}

	switch event.Status {
	case model.RefundProviderStatusPending,
		model.RefundProviderStatusRequiresAction:
		return nil
	case model.RefundProviderStatusSucceeded:
		completedAt := time.Now().UTC()
		updated, err := u.refunds.TransitionProviderStatus(
			ctx,
			request.ID,
			[]string{model.RefundStatusApprovedPendingProvider},
			model.RefundStatusCompleted,
			event.Status,
			"",
			&completedAt,
		)
		if err != nil {
			return fmt.Errorf("complete refund request: %w", err)
		}
		if !updated {
			return domain.ErrInvalidRefundStatus
		}
		// A partial refund (a return of some items) leaves the order
		// delivered and records what was paid back.
		var orderUpdated bool
		if request.ItemsSatang > 0 {
			orderUpdated, err = u.orders.MarkPartlyRefunded(
				ctx, request.OrderID, request.PaymentReference, request.AmountSatang, request.ItemsSatang,
			)
		} else {
			orderUpdated, err = u.orders.MarkRefunded(ctx, request.OrderID, request.PaymentReference)
		}
		if err != nil {
			return fmt.Errorf("mark refunded order: %w", err)
		}
		if !orderUpdated {
			return domain.ErrRefundProviderMismatch
		}
		if u.reversals != nil {
			if err := u.reversals.RecordRefund(ctx, request.OrderID); err != nil {
				return fmt.Errorf("book refund reversal: %w", err)
			}
		}
		return u.notifyRefund(ctx, request, model.RefundStatusCompleted)
	case model.RefundProviderStatusFailed,
		model.RefundProviderStatusCanceled:
		updated, err := u.refunds.TransitionProviderStatus(
			ctx,
			request.ID,
			[]string{model.RefundStatusApprovedPendingProvider},
			model.RefundStatusProviderFailed,
			event.Status,
			event.FailureReason,
			nil,
		)
		if err != nil {
			return fmt.Errorf("fail refund request: %w", err)
		}
		if !updated {
			return domain.ErrInvalidRefundStatus
		}
		return u.notifyRefund(ctx, request, model.RefundStatusProviderFailed)
	default:
		return domain.ErrRefundProviderMismatch
	}
}

func (u *RefundUsecase) notifyRefund(
	ctx context.Context,
	request *model.RefundRequest,
	status string,
) error {
	if u.notifications == nil {
		return nil
	}
	return u.notifications.CreateMany(ctx, []model.AppNotification{{
		UserID: request.CustomerID, Type: model.NotificationTypeRefund,
		Title: "Refund request updated",
		Body:  "Your refund request status changed to " + status + ".",
		Data: map[string]string{
			"refund_request_id": request.ID.Hex(), "order_id": request.OrderID.Hex(),
			"status": status,
		},
	}})
}
