package usecase

import (
	"context"
	"math"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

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
	lines, _, err := u.serverPricedCouponLines(ctx, req.Lines)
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
	lines, bundleDiscount, err := u.serverPricedCouponLines(ctx, req.Lines)
	if err != nil {
		return nil, err
	}
	quote, err := u.QuoteStack(ctx, userID, req.CouponSelection, lines)
	if err != nil {
		return nil, err
	}
	// The app compares the subtotal with its own, which knows no bundles.
	quote.SubtotalSatang += bundleDiscount
	quote.BundleDiscountSatang = bundleDiscount
	return quote, nil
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

// serverPricedCouponLines prices the lines like checkout does and says what
// bundles took off them.
func (u *CouponUsecase) serverPricedCouponLines(
	ctx context.Context,
	requests []model.CouponQuoteLineRequest,
) ([]model.CouponLine, int64, error) {
	if u.products == nil || len(requests) == 0 || len(requests) > 100 {
		return nil, 0, domain.ErrCouponInvalid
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
			return nil, 0, domain.ErrProductUnavailable
		}
		lineKey := productID.Hex() + ":" + variantID
		if seenLines[lineKey] {
			return nil, 0, domain.ErrCouponInvalid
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
		return nil, 0, err
	}
	byID := make(map[model.ID]*model.Product, len(products))
	for index := range products {
		byID[products[index].ID] = &products[index]
	}
	items := make([]model.CartItem, 0, len(parsed))
	for _, request := range parsed {
		product := byID[request.productID]
		if product == nil {
			return nil, 0, domain.ErrProductUnavailable
		}
		if err := ensureRequestedStock(
			product, request.variantID, request.quantity,
		); err != nil {
			return nil, 0, err
		}
		item, err := cartItemFromProduct(product, request.variantID, request.quantity)
		if err != nil {
			return nil, 0, err
		}
		items = append(items, item)
	}
	bundles, err := bundlesFor(ctx, u.bundles, items)
	if err != nil {
		return nil, 0, err
	}
	bundleDiscount := model.ApplyBundles(items, bundles)
	lines := make([]model.CouponLine, len(items))
	for i, item := range items {
		lines[i] = model.CouponLine{
			ProductID: item.ProductID, SellerID: item.SellerID, SubtotalSatang: item.LineTotalSatang(),
		}
	}
	return lines, bundleDiscount, nil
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
	if coupon == nil || !couponIsRunning(coupon, time.Now().UTC()) {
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
	if usageCount >= couponUsesPerUser(coupon) {
		return nil, 0, 0, domain.ErrCouponUsed
	}
	discount, err := couponDiscount(coupon, eligibleSubtotal, subtotalSatang)
	if err != nil {
		return nil, 0, 0, err
	}
	return coupon, eligibleSubtotal, discount, nil
}

// couponIsRunning says whether the coupon can be used at all right now.
func couponIsRunning(coupon *model.Coupon, now time.Time) bool {
	return couponIsUsable(coupon) && !now.Before(coupon.StartsAt) && now.Before(coupon.EndsAt) &&
		(coupon.MaxUses <= 0 || coupon.UsedCount+coupon.ReservedCount < coupon.MaxUses)
}

func couponUsesPerUser(coupon *model.Coupon) int64 {
	return max(coupon.PerUserLimit, 1)
}

// couponDiscount is what the coupon takes off the eligible part of a checkout.
func couponDiscount(coupon *model.Coupon, eligibleSubtotal, subtotalSatang int64) (int64, error) {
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
		return 0, domain.ErrCouponUsed
	}
	if discount >= eligibleSubtotal {
		discount = eligibleSubtotal
	}
	if discount >= subtotalSatang {
		discount = subtotalSatang - 1
	}
	if discount <= 0 {
		return 0, domain.ErrCouponInvalid
	}
	return discount, nil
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
