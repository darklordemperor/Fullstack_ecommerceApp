package model

import "testing"

func splitOrder() Order {
	return Order{
		ID: NewID(),
		Items: []CartItem{
			{ProductID: NewID(), PriceSatang: 10_000, Quantity: 1},
			{ProductID: NewID(), VariantID: "red", PriceSatang: 7_550, Quantity: 3, BundleDiscountSatang: 650},
			{ProductID: NewID(), PriceSatang: 3_333, Quantity: 1},
		},
		SubtotalSatang: 35_333, SellerDiscountSatang: 3_533, PlatformDiscountSatang: 2_777,
		PointsDiscountSatang: 1_500, DiscountSatang: 6_310, ShippingCostSatang: 4_000, TotalSatang: 33_023,
		CouponApplications: []OrderCouponApplication{{DiscountSatang: 3_533}, {DiscountSatang: 1_277}},
		ShipBy:             "2027-01-05",
	}
}

func TestSplitLinesKeepsEverySatang(t *testing.T) {
	order := splitOrder()
	ref := func(i int) OrderLineRef {
		return OrderLineRef{ProductID: order.Items[i].ProductID.Hex(), VariantID: order.Items[i].VariantID}
	}
	for name, lines := range map[string][]OrderLineRef{
		"first": {ref(0)}, "with variant": {ref(1)}, "two": {ref(0), ref(2)}, "named twice": {ref(2), ref(2)},
	} {
		rest, split, ok := order.SplitLines(lines)
		if !ok {
			t.Fatalf("%s: refused", name)
		}
		if len(rest.Items)+len(split.Items) != 3 || split.SplitFrom != order.ID || rest.ID != order.ID || split.ID == order.ID {
			t.Errorf("%s: %+v / %+v", name, rest, split)
		}
		for what, sums := range map[string][3]int64{
			"total":    {rest.TotalSatang, split.TotalSatang, order.TotalSatang},
			"subtotal": {rest.SubtotalSatang, split.SubtotalSatang, order.SubtotalSatang},
			"discount": {rest.DiscountSatang, split.DiscountSatang, order.DiscountSatang},
			"points":   {rest.PointsDiscountSatang, split.PointsDiscountSatang, order.PointsDiscountSatang},
			"coupon":   {rest.CouponApplications[1].DiscountSatang, split.CouponApplications[1].DiscountSatang, 1_277},
			"shipping": {rest.ShippingCostSatang, split.ShippingCostSatang, order.ShippingCostSatang},
		} {
			if sums[0]+sums[1] != sums[2] || sums[0] < 0 || sums[1] < 0 {
				t.Errorf("%s: %s %d + %d, want %d", name, what, sums[0], sums[1], sums[2])
			}
		}
		for _, part := range []Order{rest, split} {
			if part.TotalSatang != part.SubtotalSatang-part.DiscountSatang+part.ShippingCostSatang ||
				part.DiscountSatang != part.SellerDiscountSatang+part.PlatformDiscountSatang ||
				part.PointsDiscountSatang > part.PlatformDiscountSatang {
				t.Errorf("%s: amounts do not add up: %+v", name, part)
			}
		}
		if split.ShippingCostSatang != 0 || split.ShipBy != "" || split.PointsDiscountSatang%PointSatang != 0 {
			t.Errorf("%s: split = %+v", name, split)
		}
	}
	if order.CouponApplications[0].DiscountSatang != 3_533 {
		t.Error("the order itself changed")
	}
}

func TestSplitLinesRefusesWhatIsNoSplit(t *testing.T) {
	order := splitOrder()
	all := make([]OrderLineRef, 0, 3)
	for _, item := range order.Items {
		all = append(all, OrderLineRef{ProductID: item.ProductID.Hex(), VariantID: item.VariantID})
	}
	wrongVariant := all[1]
	wrongVariant.VariantID = ""
	for name, lines := range map[string][]OrderLineRef{
		"none": nil, "all": all, "another product": {{ProductID: NewID().Hex()}}, "wrong variant": {wrongVariant},
		"one of two unknown": {all[0], {ProductID: NewID().Hex()}},
	} {
		if _, _, ok := order.SplitLines(lines); ok {
			t.Errorf("%s: accepted", name)
		}
	}
}
