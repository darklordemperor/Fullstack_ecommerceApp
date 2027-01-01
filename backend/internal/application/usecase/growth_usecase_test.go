package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func TestCanonicalProductFromRequestBuildsVariants(t *testing.T) {
	active := true
	inactive := false
	product, err := canonicalProductFromRequest(model.ProductRequest{
		Name: "Running shoe", Description: "Lightweight trainer", Category: "Sports",
		Images: []string{"https://example.com/shoe.jpg"},
		Variants: []model.ProductVariantRequest{
			{SKU: "shoe-red-42", Name: "Red / 42", Price: 1299, Stock: 4, Active: &active},
			{SKU: "shoe-blue-43", Name: "Blue / 43", Price: 1399, Stock: 7, Active: &inactive},
		},
	})
	if err != nil {
		t.Fatalf("canonical product failed: %v", err)
	}
	if len(product.Variants) != 2 || product.Variants[0].ID == "" {
		t.Fatalf("expected generated variant IDs, got %+v", product.Variants)
	}
	if product.PriceSatang != 129900 || product.Stock != 4 {
		t.Fatalf("expected active minimum price/stock, got price=%d stock=%d", product.PriceSatang, product.Stock)
	}
	if product.Variants[0].SKU != "SHOE-RED-42" {
		t.Fatalf("expected canonical uppercase SKU, got %q", product.Variants[0].SKU)
	}
}

func TestVariantPhotoIsOneOfTheProductsPhotos(t *testing.T) {
	const red, blue = "https://example.com/red.jpg", "https://example.com/blue.jpg"
	request := func(photo *string, images ...string) model.ProductRequest {
		return model.ProductRequest{
			Name: "Mug", Description: "A stoneware mug", Category: "Home", Images: images,
			Variants: []model.ProductVariantRequest{{ID: "blue", SKU: "MUG-B", Name: "Blue", Price: 90, Stock: 3, Image: photo}},
		}
	}
	photo := blue
	product, err := canonicalProductFromRequest(request(&photo, red, blue))
	if err != nil || product.Variants[0].Image != blue {
		t.Fatalf("product = %+v, err %v", product, err)
	}
	line, err := cartItemFromProduct(&product, "blue", 1)
	if err != nil || line.Image != blue {
		t.Fatalf("a line shows its variant, got %+v, err %v", line, err)
	}
	if _, err := canonicalProductFromRequest(request(&photo, red)); !errors.Is(err, domain.ErrInvalidProduct) {
		t.Fatalf("a photo the product does not have: %v", err)
	}

	// An older app does not send the photo; the edit must not lose it.
	for _, tt := range []struct {
		name   string
		photo  *string
		images []string
		want   string
	}{
		{"not mentioned", nil, []string{red, blue}, blue},
		{"taken off", new(string), []string{red, blue}, ""},
		{"photo removed from the product", nil, []string{red}, ""},
	} {
		req := request(tt.photo, tt.images...)
		edited, err := canonicalProductFromRequest(req)
		if err != nil {
			t.Fatal(err)
		}
		keepVariantImages(edited, req, &product)
		if edited.Variants[0].Image != tt.want {
			t.Errorf("%s: photo %q, want %q", tt.name, edited.Variants[0].Image, tt.want)
		}
	}
}

func TestCanonicalProductFromRequestRejectsDuplicateSKUs(t *testing.T) {
	_, err := canonicalProductFromRequest(model.ProductRequest{
		Name: "Shirt", Description: "Cotton shirt", Category: "Fashion",
		Variants: []model.ProductVariantRequest{
			{SKU: "same", Name: "Small", Price: 500, Stock: 1},
			{SKU: "SAME", Name: "Large", Price: 500, Stock: 1},
		},
	})
	if !errors.Is(err, domain.ErrInvalidProduct) {
		t.Fatalf("expected invalid product, got %v", err)
	}
}

func TestCanonicalProductFromRequestRejectsOutOfRangeVariantPrice(t *testing.T) {
	_, err := canonicalProductFromRequest(model.ProductRequest{
		Name: "Shirt", Description: "Cotton shirt", Category: "Fashion",
		Variants: []model.ProductVariantRequest{
			{SKU: "HUGE", Name: "Huge price", Price: 1e39, Stock: 1},
		},
	})
	if !errors.Is(err, domain.ErrInvalidProduct) {
		t.Fatalf("expected invalid product, got %v", err)
	}
}

func TestCouponQuoteAppliesPercentCapAndSingleUse(t *testing.T) {
	userID := model.NewID()
	repo := &couponFake{coupon: &model.Coupon{
		ID: model.NewID(), Code: "SAVE20", Active: true,
		DiscountType: model.CouponDiscountPercent, DiscountValue: 20,
		MaxDiscountSatang: 15000, MinSpendSatang: 50000,
		StartsAt: time.Now().Add(-time.Hour), EndsAt: time.Now().Add(time.Hour),
	}}
	uc := NewCouponUsecase(repo)
	quote, err := uc.Quote(context.Background(), userID, " save20 ", 100000)
	if err != nil {
		t.Fatalf("quote failed: %v", err)
	}
	if quote.DiscountSatang != 15000 || quote.TotalSatang != 85000 {
		t.Fatalf("unexpected quote: %+v", quote)
	}

	repo.claimed = true
	_, err = uc.Quote(context.Background(), userID, "SAVE20", 100000)
	if !errors.Is(err, domain.ErrCouponUsed) {
		t.Fatalf("expected single-use rejection, got %v", err)
	}
}

func TestSellerCouponScopesDiscountToOwnedProducts(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	otherSellerID := model.NewID()
	productID := model.NewID()
	ownerID := sellerID
	repo := &couponFake{coupon: &model.Coupon{
		ID: model.NewID(), Code: "SHOP10",
		OwnerType: model.CouponOwnerSeller, OwnerID: &ownerID,
		CouponType: model.CouponTypeProduct,
		ScopeType:  model.CouponScopeProducts,
		ProductIDs: []model.ID{productID},
		FundedBy:   model.CouponFundedBySeller,
		Status:     model.CouponStatusActive, Active: true,
		DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
		PerUserLimit: 1,
		StartsAt:     time.Now().Add(-time.Hour),
		EndsAt:       time.Now().Add(time.Hour),
	}}
	uc := NewCouponUsecase(repo)
	quote, err := uc.Reserve(
		context.Background(),
		model.NewID(),
		"SHOP10",
		"checkout-shop-scope",
		[]model.CouponLine{
			{
				ProductID: productID, SellerID: sellerID,
				SubtotalSatang: 100000,
			},
			{
				ProductID: model.NewID(), SellerID: sellerID,
				SubtotalSatang: 50000,
			},
			{
				ProductID: productID, SellerID: otherSellerID,
				SubtotalSatang: 70000,
			},
		},
	)
	if err != nil {
		t.Fatalf("reserve seller coupon: %v", err)
	}
	if quote.EligibleSubtotalSatang != 100000 ||
		quote.DiscountSatang != 10000 ||
		quote.TotalSatang != 210000 {
		t.Fatalf("unexpected scoped quote: %+v", quote)
	}
}

func TestCouponQuoteUsesServerPricedSellerLines(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	productID := model.NewID()
	ownerID := sellerID
	repo := &couponFake{coupon: &model.Coupon{
		ID: model.NewID(), Code: "SHOP15",
		OwnerType: model.CouponOwnerSeller, OwnerID: &ownerID,
		CouponType: model.CouponTypeShop,
		ScopeType:  model.CouponScopeAll,
		FundedBy:   model.CouponFundedBySeller,
		Status:     model.CouponStatusActive, Active: true,
		DiscountType: model.CouponDiscountPercent, DiscountValue: 15,
		PerUserLimit: 1,
		StartsAt:     time.Now().Add(-time.Hour),
		EndsAt:       time.Now().Add(time.Hour),
	}}
	products := &checkoutProductRepo{products: map[model.ID]*model.Product{
		productID: {
			ID: productID, SellerID: sellerID,
			Name: "Server priced product", PriceSatang: 20000, Stock: 10,
		},
	}}
	uc := NewCouponUsecase(repo, products)

	quote, err := uc.QuoteRequest(
		context.Background(),
		model.NewID(),
		model.CouponQuoteRequest{
			Code: "SHOP15",
			Lines: []model.CouponQuoteLineRequest{{
				ProductID: productID.Hex(),
				Quantity:  2,
			}},
		},
	)
	if err != nil {
		t.Fatalf("quote seller coupon: %v", err)
	}
	if quote.SubtotalSatang != 40000 ||
		quote.EligibleSubtotalSatang != 40000 ||
		quote.DiscountSatang != 6000 {
		t.Fatalf("unexpected server-priced quote: %+v", quote)
	}
}

func TestCouponStackAppliesSellerBeforePlatform(t *testing.T) {
	t.Parallel()
	userID := model.NewID()
	sellerID := model.NewID()
	ownerID := sellerID
	now := time.Now()
	sellerCoupon := &model.Coupon{
		ID: model.NewID(), Code: "SHOP10",
		OwnerType: model.CouponOwnerSeller, OwnerID: &ownerID,
		CouponType:    model.CouponTypeShop,
		ScopeType:     model.CouponScopeAll,
		FundedBy:      model.CouponFundedBySeller,
		StackingGroup: model.CouponStackingGroupSeller,
		Status:        model.CouponStatusActive, Active: true,
		DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
		PerUserLimit: 1,
		StartsAt:     now.Add(-time.Hour), EndsAt: now.Add(time.Hour),
	}
	platformCoupon := &model.Coupon{
		ID: model.NewID(), Code: "PLATFORM10",
		OwnerType:     model.CouponOwnerPlatform,
		CouponType:    model.CouponTypePlatform,
		ScopeType:     model.CouponScopeAll,
		FundedBy:      model.CouponFundedByPlatform,
		StackingGroup: model.CouponStackingGroupPlatform,
		Status:        model.CouponStatusActive, Active: true,
		DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
		PerUserLimit: 1,
		StartsAt:     now.Add(-time.Hour), EndsAt: now.Add(time.Hour),
	}
	repo := &couponFake{coupons: map[string]*model.Coupon{
		sellerCoupon.Code:   sellerCoupon,
		platformCoupon.Code: platformCoupon,
	}}
	uc := NewCouponUsecase(repo)
	stack, err := uc.ReserveStack(
		context.Background(),
		userID,
		model.CouponSelection{
			SellerCode:   sellerCoupon.Code,
			PlatformCode: platformCoupon.Code,
		},
		"checkout-stack-0001",
		[]model.CouponLine{
			{
				ProductID:      model.NewID(),
				SellerID:       sellerID,
				SubtotalSatang: 100000,
			},
			{
				ProductID:      model.NewID(),
				SellerID:       model.NewID(),
				SubtotalSatang: 50000,
			},
		},
	)
	if err != nil {
		t.Fatalf("reserve coupon stack: %v", err)
	}
	if len(stack.Applications) != 2 {
		t.Fatalf("expected two applications, got %+v", stack)
	}
	if stack.Applications[0].Code != sellerCoupon.Code ||
		stack.Applications[0].DiscountSatang != 10000 {
		t.Fatalf("seller coupon was not applied first: %+v", stack.Applications)
	}
	if stack.Applications[1].Code != platformCoupon.Code ||
		stack.Applications[1].SubtotalSatang != 140000 ||
		stack.Applications[1].DiscountSatang != 14000 {
		t.Fatalf("platform coupon did not use remaining subtotal: %+v", stack.Applications)
	}
	if stack.SellerDiscountSatang != 10000 ||
		stack.PlatformDiscountSatang != 14000 ||
		stack.TotalSatang != 126000 {
		t.Fatalf("unexpected stack totals: %+v", stack)
	}
	if len(repo.reservations) != 2 ||
		repo.reservations[0].couponID != sellerCoupon.ID ||
		repo.reservations[1].couponID != platformCoupon.ID {
		t.Fatalf("expected deterministic reservations, got %+v", repo.reservations)
	}
}

func TestCouponStackRejectsCouponInWrongExplicitGroup(t *testing.T) {
	t.Parallel()
	now := time.Now()
	platformCoupon := &model.Coupon{
		ID: model.NewID(), Code: "PLATFORM10",
		OwnerType:  model.CouponOwnerPlatform,
		CouponType: model.CouponTypePlatform,
		ScopeType:  model.CouponScopeAll,
		FundedBy:   model.CouponFundedByPlatform,
		Status:     model.CouponStatusActive, Active: true,
		DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
		PerUserLimit: 1,
		StartsAt:     now.Add(-time.Hour), EndsAt: now.Add(time.Hour),
	}
	repo := &couponFake{coupons: map[string]*model.Coupon{
		platformCoupon.Code: platformCoupon,
	}}
	uc := NewCouponUsecase(repo)
	_, err := uc.QuoteStack(
		context.Background(),
		model.NewID(),
		model.CouponSelection{SellerCode: platformCoupon.Code},
		[]model.CouponLine{{
			ProductID:      model.NewID(),
			SellerID:       model.NewID(),
			SubtotalSatang: 10000,
		}},
	)
	if !errors.Is(err, domain.ErrCouponInvalid) {
		t.Fatalf("expected wrong stacking group rejection, got %v", err)
	}
}

func TestSellerCouponActivationEnqueuesFollowerFanoutOnce(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	ownerID := sellerID
	now := time.Now().UTC()
	coupon := &model.Coupon{
		ID:            model.NewID(),
		Code:          "FOLLOW10",
		Description:   "Follower launch offer",
		OwnerType:     model.CouponOwnerSeller,
		OwnerID:       &ownerID,
		Status:        model.CouponStatusDraft,
		Visibility:    model.CouponVisibilityFollowers,
		Active:        false,
		StartsAt:      now.Add(-time.Minute),
		EndsAt:        now.Add(time.Hour),
		DiscountType:  model.CouponDiscountPercent,
		DiscountValue: 10,
	}
	repo := &couponFake{coupon: coupon}
	outbox := &notificationOutboxFake{}
	uc := NewCouponUsecase(repo).WithFollowerFanout(outbox, checkoutTx{})

	updated, err := uc.UpdateSellerStatus(
		context.Background(),
		sellerID,
		coupon.ID,
		model.CouponStatusActive,
	)
	if err != nil {
		t.Fatalf("activate seller coupon: %v", err)
	}
	if updated.Status != model.CouponStatusActive || !updated.Active {
		t.Fatalf("expected active coupon, got %+v", updated)
	}
	if len(outbox.events) != 1 {
		t.Fatalf("expected one fanout event, got %d", len(outbox.events))
	}
	event := outbox.events[0]
	if event.Type != model.NotificationTypeVoucher ||
		event.SellerID != sellerID ||
		event.Data["coupon_id"] != coupon.ID.Hex() {
		t.Fatalf("unexpected fanout event: %+v", event)
	}

	if _, err := uc.UpdateSellerStatus(
		context.Background(),
		sellerID,
		coupon.ID,
		model.CouponStatusActive,
	); err != nil {
		t.Fatalf("repeat activation: %v", err)
	}
	if len(outbox.events) != 1 {
		t.Fatalf("repeated active status must not duplicate fanout, got %d",
			len(outbox.events))
	}
}

func TestSellerDraftAndCodeOnlyCouponsDoNotFanout(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	now := time.Now().UTC()
	outbox := &notificationOutboxFake{}
	repo := &couponFake{}
	uc := NewCouponUsecase(repo).WithFollowerFanout(outbox, checkoutTx{})

	_, err := uc.CreateSeller(context.Background(), sellerID, model.CouponRequest{
		Code: "DRAFT10", Description: "Draft offer",
		DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
		Status: model.CouponStatusDraft, Visibility: model.CouponVisibilityPublic,
		StartsAt: now, EndsAt: now.Add(time.Hour),
	})
	if err != nil {
		t.Fatalf("create draft coupon: %v", err)
	}
	if len(outbox.events) != 0 {
		t.Fatalf("draft coupon must not fan out, got %d events", len(outbox.events))
	}

	_, err = uc.CreateSeller(context.Background(), sellerID, model.CouponRequest{
		Code: "SECRET10", Description: "Code only offer",
		DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
		Status: model.CouponStatusActive, Visibility: model.CouponVisibilityCodeOnly,
		Active: true, StartsAt: now.Add(-time.Minute), EndsAt: now.Add(time.Hour),
	})
	if err != nil {
		t.Fatalf("create code-only coupon: %v", err)
	}
	if len(outbox.events) != 0 {
		t.Fatalf("code-only coupon must not fan out, got %d events", len(outbox.events))
	}
}

func TestCouponCreationRecordsTheResponsibleAdminOrSeller(t *testing.T) {
	t.Parallel()
	now := time.Now().UTC()
	adminID := model.NewID()
	platformRepo := &couponFake{}
	platform := NewCouponUsecase(platformRepo)
	created, err := platform.CreatePlatform(
		context.Background(),
		adminID,
		model.CouponRequest{
			Code: "PLATFORM10", Description: "Platform campaign",
			DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
			Active: true, StartsAt: now, EndsAt: now.Add(time.Hour),
		},
	)
	if err != nil {
		t.Fatalf("create platform coupon: %v", err)
	}
	if created.CreatedByID == nil || *created.CreatedByID != adminID ||
		created.CreatedByRole != "admin" {
		t.Fatalf("platform coupon attribution missing: %+v", created)
	}

	sellerID := model.NewID()
	sellerRepo := &couponFake{}
	seller := NewCouponUsecase(sellerRepo)
	created, err = seller.CreateSeller(
		context.Background(),
		sellerID,
		model.CouponRequest{
			Code: "SHOP10", Description: "Seller campaign",
			DiscountType: model.CouponDiscountPercent, DiscountValue: 10,
			Active: true, StartsAt: now, EndsAt: now.Add(time.Hour),
		},
	)
	if err != nil {
		t.Fatalf("create seller coupon: %v", err)
	}
	if created.CreatedByID == nil || *created.CreatedByID != sellerID ||
		created.CreatedByRole != "seller" {
		t.Fatalf("seller coupon attribution missing: %+v", created)
	}
}

func TestCouponLineAllocationConsumesExactDiscountAfterIntegerRounding(
	t *testing.T,
) {
	t.Parallel()
	lines := []model.CouponLine{
		{ProductID: model.NewID(), SubtotalSatang: 1},
		{ProductID: model.NewID(), SubtotalSatang: 1},
		{ProductID: model.NewID(), SubtotalSatang: 1},
	}
	coupon := &model.Coupon{
		OwnerType: model.CouponOwnerPlatform,
		ScopeType: model.CouponScopeAll,
	}

	remaining := allocateCouponLineDiscount(lines, coupon, 2)
	if total := couponLinesTotal(remaining); total != 1 {
		t.Fatalf("expected one satang after exact allocation, got %d", total)
	}
}

func TestSellerCouponStatusUpdateIsOwnerScoped(t *testing.T) {
	t.Parallel()
	ownerID := model.NewID()
	coupon := &model.Coupon{
		ID: model.NewID(), Code: "OWNER10",
		OwnerType: model.CouponOwnerSeller, OwnerID: &ownerID,
		Status: model.CouponStatusActive, Active: true,
		StartsAt: time.Now().Add(-time.Hour),
		EndsAt:   time.Now().Add(time.Hour),
	}
	repo := &couponFake{coupon: coupon}
	uc := NewCouponUsecase(repo)
	_, err := uc.UpdateSellerStatus(
		context.Background(),
		model.NewID(),
		coupon.ID,
		model.CouponStatusPaused,
	)
	if !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("expected owner-scoped not found, got %v", err)
	}
	updated, err := uc.UpdateSellerStatus(
		context.Background(),
		ownerID,
		coupon.ID,
		model.CouponStatusPaused,
	)
	if err != nil {
		t.Fatalf("owner status update: %v", err)
	}
	if updated.Status != model.CouponStatusPaused || updated.Active {
		t.Fatalf("expected paused inactive coupon, got %+v", updated)
	}
}

func TestCreateSellerCouponRejectsAnotherSellersProduct(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	productID := model.NewID()
	repo := &couponFake{}
	products := &checkoutProductRepo{products: map[model.ID]*model.Product{
		productID: {
			ID: productID, SellerID: model.NewID(),
			Name: "Another seller product",
		},
	}}
	uc := NewCouponUsecase(repo, products)
	_, err := uc.CreateSeller(
		context.Background(),
		sellerID,
		model.CouponRequest{
			Code: "OTHER10", Description: "Not allowed",
			CouponType:    model.CouponTypeProduct,
			ProductIDs:    []string{productID.Hex()},
			DiscountType:  model.CouponDiscountPercent,
			DiscountValue: 10, Active: true,
			StartsAt: time.Now().Add(-time.Hour),
			EndsAt:   time.Now().Add(time.Hour),
		},
	)
	if !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("expected product ownership guard, got %v", err)
	}
}

func TestReviewRequiresDeliveredPurchaseAndUpdatesRating(t *testing.T) {
	customerID := model.NewID()
	productID := model.NewID()
	products := &checkoutProductRepo{products: map[model.ID]*model.Product{
		productID: {ID: productID, Name: "Keyboard", PriceSatang: 10000},
	}}
	orders := &checkoutOrderRepo{}
	engagement := &engagementFake{}
	uc := NewEngagementUsecase(
		engagement, products, orders,
		&checkoutUserRepo{user: &model.User{ID: customerID, Name: "Ada", Lastname: "Lovelace"}},
		checkoutTx{},
	)
	request := model.ReviewRequest{Rating: 5, Title: "Excellent", Body: "Works exactly as expected."}

	eligibility, err := uc.ReviewEligibility(
		context.Background(), customerID, productID,
	)
	if err != nil {
		t.Fatalf("review eligibility failed: %v", err)
	}
	if eligibility.Eligible ||
		eligibility.Reason != model.ReviewEligibilityDeliveredPurchaseRequired {
		t.Fatalf("expected delivered-purchase requirement, got %+v", eligibility)
	}

	err = uc.Review(context.Background(), customerID, productID, request)
	if !errors.Is(err, domain.ErrReviewNotVerified) {
		t.Fatalf("expected verified-purchase guard, got %v", err)
	}

	orders.verified = true
	eligibility, err = uc.ReviewEligibility(
		context.Background(), customerID, productID,
	)
	if err != nil {
		t.Fatalf("verified review eligibility failed: %v", err)
	}
	if !eligibility.Eligible ||
		eligibility.Reason != model.ReviewEligibilityEligible {
		t.Fatalf("expected eligible review state, got %+v", eligibility)
	}
	if err := uc.Review(context.Background(), customerID, productID, request); err != nil {
		t.Fatalf("verified review failed: %v", err)
	}
	if engagement.review == nil || !engagement.review.VerifiedPurchase {
		t.Fatalf("expected persisted verified review, got %+v", engagement.review)
	}
}

func TestRefundRiskSignals(t *testing.T) {
	tests := []struct {
		name      string
		refunds   int64
		delivered int64
		total     int64
		wantScore int
		wantFlags int
	}{
		{name: "low risk", refunds: 0, delivered: 5, total: 100000, wantScore: 0, wantFlags: 0},
		{name: "repeat and ratio", refunds: 3, delivered: 4, total: 100000, wantScore: 65, wantFlags: 2},
		{name: "high value", refunds: 0, delivered: 1, total: 10_000_000, wantScore: 20, wantFlags: 1},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			score, flags := refundRisk(tt.refunds, tt.delivered, tt.total)
			if score != tt.wantScore || len(flags) != tt.wantFlags {
				t.Fatalf("got score=%d flags=%v", score, flags)
			}
		})
	}
}

type couponFake struct {
	coupon        *model.Coupon
	coupons       map[string]*model.Coupon
	created       *model.Coupon
	claimed       bool
	redeemCalls   int
	releaseCalls  int
	reservations  []couponReservationFake
	followReward  *model.Coupon
	rewardAllowed bool
}

type couponReservationFake struct {
	couponID       model.ID
	checkoutKey    string
	discountSatang int64
}

func (f *couponFake) Create(_ context.Context, coupon *model.Coupon) error {
	if coupon.ID.IsZero() {
		coupon.ID = model.NewID()
	}
	coupon.UpdatedAt = time.Now().UTC()
	f.created = coupon
	return nil
}
func (f *couponFake) List(context.Context, int, int) ([]model.Coupon, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}
func (f *couponFake) ListByOwner(
	context.Context,
	string,
	model.ID,
	int,
	int,
) ([]model.Coupon, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}
func (f *couponFake) FindByCode(
	_ context.Context,
	code string,
) (*model.Coupon, error) {
	if len(f.coupons) > 0 {
		return f.coupons[code], nil
	}
	return f.coupon, nil
}
func (f *couponFake) FindByID(
	_ context.Context,
	id model.ID,
) (*model.Coupon, error) {
	if f.coupon != nil && f.coupon.ID == id {
		return f.coupon, nil
	}
	for _, coupon := range f.coupons {
		if coupon.ID == id {
			return coupon, nil
		}
	}
	return nil, nil
}
func (f *couponFake) UpdateStatus(
	_ context.Context,
	id model.ID,
	ownerID *model.ID,
	status string,
	active bool,
) (*model.Coupon, error) {
	coupon, _ := f.FindByID(context.Background(), id)
	if coupon == nil {
		return nil, nil
	}
	if ownerID != nil &&
		(coupon.OwnerID == nil || *coupon.OwnerID != *ownerID) {
		return nil, nil
	}
	coupon.Status = status
	coupon.Active = active
	coupon.UpdatedAt = time.Now().UTC()
	return coupon, nil
}
func (f *couponFake) UsageCount(context.Context, model.ID, model.ID) (int64, error) {
	if f.claimed {
		return 1, nil
	}
	return 0, nil
}
func (f *couponFake) Reserve(
	_ context.Context,
	coupon *model.Coupon,
	_ model.ID,
	checkoutKey string,
	discountSatang int64,
) error {
	if f.claimed {
		return domain.ErrCouponUsed
	}
	f.reservations = append(f.reservations, couponReservationFake{
		couponID:       coupon.ID,
		checkoutKey:    checkoutKey,
		discountSatang: discountSatang,
	})
	return nil
}
func (f *couponFake) RedeemCheckout(context.Context, string) error {
	f.redeemCalls++
	return nil
}
func (f *couponFake) GiveBack(context.Context, string, model.ID, model.ID, int) error { return nil }

func (f *couponFake) ReleaseCheckout(context.Context, string) error {
	f.releaseCalls++
	return nil
}

func (*couponFake) ListPublicBySeller(
	context.Context,
	model.ID,
	int,
) ([]model.ShopVoucher, error) {
	return []model.ShopVoucher{}, nil
}

func (f *couponFake) FindActiveFollowReward(
	context.Context,
	model.ID,
) (*model.Coupon, error) {
	return f.followReward, nil
}

func (f *couponFake) HasFollowReward(
	context.Context,
	model.ID,
	model.ID,
) (bool, error) {
	if f.followReward == nil {
		return true, nil
	}
	return f.rewardAllowed, nil
}

type notificationOutboxFake struct {
	events  []*model.NotificationOutboxEvent
	failed  []model.ID
	retryAt []time.Time
	dead    []model.ID
}

func (f *notificationOutboxFake) DeadLetter(_ context.Context, id model.ID, _, _ string) error {
	f.dead = append(f.dead, id)
	return nil
}

func (f *notificationOutboxFake) Enqueue(
	_ context.Context,
	event *model.NotificationOutboxEvent,
) error {
	copy := *event
	f.events = append(f.events, &copy)
	return nil
}

func (*notificationOutboxFake) Claim(
	context.Context,
	string,
	time.Duration,
) (*model.NotificationOutboxEvent, error) {
	return nil, nil
}

func (*notificationOutboxFake) Complete(
	context.Context,
	model.ID,
	string,
) error {
	return nil
}

func (f *notificationOutboxFake) Fail(
	_ context.Context,
	id model.ID,
	_ string,
	_ string,
	retryAt time.Time,
) error {
	f.failed = append(f.failed, id)
	f.retryAt = append(f.retryAt, retryAt)
	return nil
}

type engagementFake struct {
	review *model.Review
}

func (*engagementFake) AddWishlist(context.Context, *model.WishlistEntry) (bool, error) {
	return true, nil
}
func (*engagementFake) RemoveWishlist(context.Context, model.ID, model.ID) (bool, error) {
	return true, nil
}
func (*engagementFake) ListWishlisterIDs(context.Context, model.ID, model.ID, int) ([]model.ID, error) {
	return nil, nil
}
func (*engagementFake) IsWishlisted(context.Context, model.ID, model.ID) (bool, error) {
	return false, nil
}
func (*engagementFake) WishlistProductIDs(context.Context, model.ID, int) ([]model.ID, error) {
	return nil, nil
}
func (*engagementFake) RecordView(context.Context, *model.RecentlyViewedEntry) (bool, error) {
	return true, nil
}
func (*engagementFake) RecentProductIDs(context.Context, model.ID, int) ([]model.ID, error) {
	return nil, nil
}
func (f *engagementFake) UpsertReview(_ context.Context, review *model.Review) error {
	f.review = review
	return nil
}
func (*engagementFake) ReviewPage(context.Context, model.ID, model.ReviewQuery) (*model.ReviewPage, error) {
	return &model.ReviewPage{}, nil
}
func (f *engagementFake) FindReview(_ context.Context, id model.ID) (*model.Review, error) {
	if f.review == nil || f.review.ID != id {
		return nil, nil
	}
	return f.review, nil
}
func (f *engagementFake) DeleteReview(_ context.Context, id model.ID) (bool, error) {
	if f.review == nil || f.review.ID != id {
		return false, nil
	}
	f.review = nil
	return true, nil
}
func (f *engagementFake) RemoveReviewPhoto(_ context.Context, id model.ID, url string) (bool, error) {
	if f.review == nil || f.review.ID != id {
		return false, nil
	}
	for i, photo := range f.review.Photos {
		if photo.URL == url {
			f.review.Photos = append(f.review.Photos[:i:i], f.review.Photos[i+1:]...)
			return true, nil
		}
	}
	return false, nil
}
func (f *engagementFake) ReviewSummary(context.Context, model.ID) (model.ReviewSummary, error) {
	if f.review == nil {
		return model.ReviewSummary{}, nil
	}
	return model.ReviewSummary{Average: float64(f.review.Rating), Count: 1}, nil
}
