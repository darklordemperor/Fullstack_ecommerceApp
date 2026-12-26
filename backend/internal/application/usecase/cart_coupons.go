package usecase

import (
	"context"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func (u *CartUsecase) applyCouponStack(
	ctx context.Context,
	userID model.ID,
	checkoutKey string,
	selection model.CouponSelection,
	orders []model.Order,
) error {
	if selection.LegacyCode == "" &&
		selection.SellerCode == "" &&
		selection.PlatformCode == "" {
		return nil
	}
	if u.coupons == nil {
		return domain.ErrCouponInvalid
	}
	lines := couponLinesFromOrders(orders)
	stack, err := u.coupons.ReserveStack(
		ctx, userID, selection, checkoutKey, lines,
	)
	if err != nil {
		return err
	}
	allocateCouponStackToOrders(orders, stack)
	return nil
}

func allocateOrderDiscount(
	orders []model.Order,
	quote *model.CouponQuote,
) {
	allocateCouponStackToOrders(orders, &model.CouponStackQuote{
		Applications: []model.CouponQuote{*quote},
	})
}

type orderCouponLine struct {
	orderIndex      int
	productID       model.ID
	sellerID        model.ID
	remainingSatang int64
}

func allocateCouponStackToOrders(
	orders []model.Order,
	stack *model.CouponStackQuote,
) {
	lines := make([]orderCouponLine, 0)
	for orderIndex := range orders {
		for _, item := range orders[orderIndex].Items {
			lines = append(lines, orderCouponLine{
				orderIndex:      orderIndex,
				productID:       item.ProductID,
				sellerID:        orders[orderIndex].SellerID,
				remainingSatang: item.PriceSatang * int64(item.Quantity),
			})
		}
	}
	for _, quote := range stack.Applications {
		eligibleIndexes := make([]int, 0, len(lines))
		var eligibleTotal int64
		for index := range lines {
			if !orderCouponLineIsEligible(lines[index], quote) {
				continue
			}
			eligibleIndexes = append(eligibleIndexes, index)
			eligibleTotal += lines[index].remainingSatang
		}
		if eligibleTotal <= 0 {
			continue
		}
		orderDiscounts := make(map[int]int64, len(orders))
		remainingDiscount := quote.DiscountSatang
		remainingEligible := eligibleTotal
		for position, index := range eligibleIndexes {
			discount := remainingDiscount
			if position < len(eligibleIndexes)-1 {
				discount = lines[index].remainingSatang *
					remainingDiscount / remainingEligible
			}
			if discount > lines[index].remainingSatang {
				discount = lines[index].remainingSatang
			}
			lineBalance := lines[index].remainingSatang
			lines[index].remainingSatang -= discount
			remainingDiscount -= discount
			remainingEligible -= lineBalance
			orderDiscounts[lines[index].orderIndex] += discount
		}
		for orderIndex, discount := range orderDiscounts {
			if discount <= 0 {
				continue
			}
			if orders[orderIndex].CouponCode == "" {
				orders[orderIndex].CouponCode = quote.Code
			}
			orders[orderIndex].DiscountSatang += discount
			if quote.FundedBy == model.CouponFundedBySeller {
				orders[orderIndex].SellerDiscountSatang += discount
			} else {
				orders[orderIndex].PlatformDiscountSatang += discount
			}
			orders[orderIndex].CouponApplications = append(
				orders[orderIndex].CouponApplications,
				model.OrderCouponApplication{
					CouponID:       quote.CouponID,
					Code:           quote.Code,
					OwnerType:      quote.OwnerType,
					CouponType:     quote.CouponType,
					FundedBy:       quote.FundedBy,
					StackingGroup:  quote.StackingGroup,
					DiscountSatang: discount,
				},
			)
		}
	}
	for i := range orders {
		orders[i].TotalSatang = orders[i].SubtotalSatang -
			orders[i].DiscountSatang
		orders[i].Total = satangToBaht(orders[i].TotalSatang)
	}
}

func orderCouponLineIsEligible(
	line orderCouponLine,
	quote model.CouponQuote,
) bool {
	if line.remainingSatang <= 0 {
		return false
	}
	if quote.OwnerType == model.CouponOwnerSeller &&
		(quote.OwnerID == nil || line.sellerID != *quote.OwnerID) {
		return false
	}
	if len(quote.ProductIDs) == 0 {
		return true
	}
	for _, productID := range quote.ProductIDs {
		if line.productID == productID {
			return true
		}
	}
	return false
}

func couponLinesFromOrders(orders []model.Order) []model.CouponLine {
	lines := make([]model.CouponLine, 0)
	for _, order := range orders {
		for _, item := range order.Items {
			lines = append(lines, model.CouponLine{
				ProductID:      item.ProductID,
				SellerID:       order.SellerID,
				SubtotalSatang: item.PriceSatang * int64(item.Quantity),
			})
		}
	}
	return lines
}
