package usecase

import (
	"testing"

	"ecommerce/backend/internal/domain/model"
)

func TestNormalizeCartItemsMergesDuplicateProducts(t *testing.T) {
	productID := model.NewID()
	otherID := model.NewID()

	items := normalizeCartItems([]model.CartItem{
		{ProductID: productID, Name: "Keyboard", Price: 1200, Quantity: 1},
		{ProductID: otherID, Name: "Mouse", Price: 450, Quantity: 1},
		{ProductID: productID, Name: "Keyboard", Price: 1200, Quantity: 2},
	})

	if len(items) != 2 {
		t.Fatalf("expected 2 unique cart items, got %d: %#v", len(items), items)
	}
	if items[0].ProductID != productID || items[0].Quantity != 3 {
		t.Fatalf("expected first product quantity 3, got %#v", items[0])
	}
	if items[1].ProductID != otherID || items[1].Quantity != 1 {
		t.Fatalf("expected second product quantity 1, got %#v", items[1])
	}
}

func TestSplitCheckoutItemsKeepsUnselectedCartItems(t *testing.T) {
	selectedID := model.NewID()
	keptID := model.NewID()

	selected, remaining := splitCheckoutItems([]model.CartItem{
		{ProductID: selectedID, Name: "Keyboard", Price: 1200, Quantity: 1},
		{ProductID: keptID, Name: "Mouse", Price: 450, Quantity: 1},
	}, map[string]bool{selectedID.Hex() + ":*": true})

	if len(selected) != 1 || selected[0].ProductID != selectedID {
		t.Fatalf("expected only selected product for checkout, got %#v", selected)
	}
	if len(remaining) != 1 || remaining[0].ProductID != keptID {
		t.Fatalf("expected unselected product to stay in cart, got %#v", remaining)
	}
}

func TestAllocateSellerCouponOnlyDiscountsEligibleShop(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	otherSellerID := model.NewID()
	productID := model.NewID()
	ownerID := sellerID
	orders := []model.Order{
		{
			SellerID: sellerID,
			Items: []model.CartItem{{
				ProductID: productID, PriceSatang: 10000, Quantity: 1,
			}},
			SubtotalSatang: 10000, TotalSatang: 10000, Total: 100,
		},
		{
			SellerID: otherSellerID,
			Items: []model.CartItem{{
				ProductID: model.NewID(), PriceSatang: 20000, Quantity: 1,
			}},
			SubtotalSatang: 20000, TotalSatang: 20000, Total: 200,
		},
	}
	allocateOrderDiscount(orders, &model.CouponQuote{
		CouponID: model.NewID(), Code: "SHOP10",
		OwnerType: model.CouponOwnerSeller, OwnerID: &ownerID,
		CouponType:             model.CouponTypeShop,
		FundedBy:               model.CouponFundedBySeller,
		EligibleSubtotalSatang: 10000, DiscountSatang: 1000,
	})

	if orders[0].SellerDiscountSatang != 1000 ||
		orders[0].TotalSatang != 9000 ||
		len(orders[0].CouponApplications) != 1 {
		t.Fatalf("expected seller-funded discount on first order, got %+v", orders[0])
	}
	if orders[1].DiscountSatang != 0 ||
		orders[1].TotalSatang != 20000 ||
		len(orders[1].CouponApplications) != 0 {
		t.Fatalf("expected other shop to remain unchanged, got %+v", orders[1])
	}
}

func TestAllocateCouponStackPreservesFundingAndRemainingBalances(t *testing.T) {
	t.Parallel()
	sellerID := model.NewID()
	otherSellerID := model.NewID()
	ownerID := sellerID
	orders := []model.Order{
		{
			SellerID: sellerID,
			Items: []model.CartItem{{
				ProductID:   model.NewID(),
				PriceSatang: 100000,
				Quantity:    1,
			}},
			SubtotalSatang: 100000,
			TotalSatang:    100000,
		},
		{
			SellerID: otherSellerID,
			Items: []model.CartItem{{
				ProductID:   model.NewID(),
				PriceSatang: 50000,
				Quantity:    1,
			}},
			SubtotalSatang: 50000,
			TotalSatang:    50000,
		},
	}
	allocateCouponStackToOrders(orders, &model.CouponStackQuote{
		Applications: []model.CouponQuote{
			{
				CouponID:       model.NewID(),
				Code:           "SHOP10",
				OwnerType:      model.CouponOwnerSeller,
				OwnerID:        &ownerID,
				CouponType:     model.CouponTypeShop,
				FundedBy:       model.CouponFundedBySeller,
				StackingGroup:  model.CouponStackingGroupSeller,
				DiscountSatang: 10000,
			},
			{
				CouponID:       model.NewID(),
				Code:           "PLATFORM10",
				OwnerType:      model.CouponOwnerPlatform,
				CouponType:     model.CouponTypePlatform,
				FundedBy:       model.CouponFundedByPlatform,
				StackingGroup:  model.CouponStackingGroupPlatform,
				DiscountSatang: 14000,
			},
		},
	})
	if orders[0].SellerDiscountSatang != 10000 ||
		orders[0].PlatformDiscountSatang != 9000 ||
		orders[0].TotalSatang != 81000 ||
		len(orders[0].CouponApplications) != 2 {
		t.Fatalf("unexpected first seller allocation: %+v", orders[0])
	}
	if orders[1].SellerDiscountSatang != 0 ||
		orders[1].PlatformDiscountSatang != 5000 ||
		orders[1].TotalSatang != 45000 ||
		len(orders[1].CouponApplications) != 1 {
		t.Fatalf("unexpected second seller allocation: %+v", orders[1])
	}
	if orders[0].CouponApplications[0].FundedBy !=
		model.CouponFundedBySeller ||
		orders[0].CouponApplications[1].FundedBy !=
			model.CouponFundedByPlatform {
		t.Fatalf(
			"funding snapshots were not preserved: %+v",
			orders[0].CouponApplications,
		)
	}
}

func TestAllocateCouponStackConsumesExactDiscountAfterIntegerRounding(
	t *testing.T,
) {
	t.Parallel()
	orders := make([]model.Order, 3)
	for i := range orders {
		orders[i] = model.Order{
			SellerID: model.NewID(),
			Items: []model.CartItem{{
				ProductID:   model.NewID(),
				PriceSatang: 1,
				Quantity:    1,
			}},
			SubtotalSatang: 1,
			TotalSatang:    1,
		}
	}

	allocateCouponStackToOrders(orders, &model.CouponStackQuote{
		Applications: []model.CouponQuote{{
			CouponID:       model.NewID(),
			Code:           "TWO-SATANG",
			OwnerType:      model.CouponOwnerPlatform,
			CouponType:     model.CouponTypePlatform,
			FundedBy:       model.CouponFundedByPlatform,
			StackingGroup:  model.CouponStackingGroupPlatform,
			DiscountSatang: 2,
		}},
	})

	var discount, total int64
	for _, order := range orders {
		discount += order.DiscountSatang
		total += order.TotalSatang
		if order.TotalSatang < 0 {
			t.Fatalf("order total must not be negative: %+v", order)
		}
	}
	if discount != 2 || total != 1 {
		t.Fatalf("expected exact allocation discount=2 total=1, got %d and %d", discount, total)
	}
}

func TestCartItemFromProductIncludesSellerShopData(t *testing.T) {
	productID := model.NewID()
	sellerID := model.NewID()

	item, err := cartItemFromProduct(&model.Product{
		ID:         productID,
		SellerID:   sellerID,
		SellerName: "Ada Shop",
		Name:       "Keyboard",
		Price:      1200,
		Images:     []string{"image-1"},
	}, "", 2)
	if err != nil {
		t.Fatalf("cartItemFromProduct returned error: %v", err)
	}

	if item.ProductID != productID || item.SellerID != sellerID {
		t.Fatalf("expected product and seller ids copied, got %#v", item)
	}
	if item.SellerName != "Ada Shop" {
		t.Fatalf("expected seller name copied, got %#v", item)
	}
	if item.Image != "image-1" || item.Quantity != 2 {
		t.Fatalf("expected image and quantity copied, got %#v", item)
	}
}

func TestCartItemWithProductDetailsHydratesLegacyCartItem(t *testing.T) {
	productID := model.NewID()
	sellerID := model.NewID()

	item, err := cartItemWithProductDetails(model.CartItem{
		ProductID: productID,
		Quantity:  3,
	}, &model.Product{
		ID:         productID,
		SellerID:   sellerID,
		SellerName: "Grace Store",
		Name:       "Monitor",
		Price:      3500,
		Images:     []string{"image-2"},
	})
	if err != nil {
		t.Fatalf("cartItemWithProductDetails returned error: %v", err)
	}

	if item.SellerName != "Grace Store" || item.SellerID != sellerID {
		t.Fatalf("expected seller data hydrated, got %#v", item)
	}
	if item.Name != "Monitor" || item.Price != 3500 || item.Image != "image-2" {
		t.Fatalf("expected product display data hydrated, got %#v", item)
	}
	if item.Quantity != 3 {
		t.Fatalf("expected quantity preserved, got %#v", item)
	}
}

func TestCheckoutFingerprintIsStableAcrossSelectionOrder(t *testing.T) {
	first := model.NewID()
	second := model.NewID()
	a := checkoutFingerprint(map[string]bool{
		first.Hex() + ":*": true, second.Hex() + ":*": true,
	}, "")
	b := checkoutFingerprint(map[string]bool{
		second.Hex() + ":*": true, first.Hex() + ":*": true,
	}, "")
	if a != b {
		t.Fatalf("expected stable fingerprint, got %q and %q", a, b)
	}
}

func TestCheckoutFingerprintIncludesCouponStackGroups(t *testing.T) {
	t.Parallel()
	selected := map[string]bool{model.NewID().Hex() + ":*": true}
	first := checkoutStackFingerprint(selected, model.CouponSelection{
		SellerCode:   "SHOP10",
		PlatformCode: "PLATFORM10",
	})
	second := checkoutStackFingerprint(selected, model.CouponSelection{
		SellerCode:   "SHOP10",
		PlatformCode: "PLATFORM20",
	})
	if first == second {
		t.Fatal("coupon stack changes must change the idempotency fingerprint")
	}
}

func TestSplitCheckoutItemsSelectsOnlyRequestedVariantLine(t *testing.T) {
	productID := model.NewID()
	selected, remaining := splitCheckoutItems([]model.CartItem{
		{ProductID: productID, VariantID: "small-black", Quantity: 1},
		{ProductID: productID, VariantID: "large-black", Quantity: 1},
	}, map[string]bool{productID.Hex() + ":large-black": true})

	if len(selected) != 1 || selected[0].VariantID != "large-black" {
		t.Fatalf("expected only large-black selected, got %#v", selected)
	}
	if len(remaining) != 1 || remaining[0].VariantID != "small-black" {
		t.Fatalf("expected small-black to remain, got %#v", remaining)
	}
}
