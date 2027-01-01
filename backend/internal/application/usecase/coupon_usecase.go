package usecase

import (
	"context"
	"fmt"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

type CouponUsecase struct {
	coupons  domain.CouponRepository
	products domain.ProductRepository
	outbox   domain.NotificationOutboxRepository
	tx       domain.TransactionManager
	bundles  bundleSource
}

// WithBundles quotes vouchers on what is left after the shops' bundles.
func (u *CouponUsecase) WithBundles(bundles bundleSource) *CouponUsecase {
	u.bundles = bundles
	return u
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
