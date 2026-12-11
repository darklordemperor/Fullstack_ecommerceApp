package model

import "testing"

func TestShareOfRoundsHalfUp(t *testing.T) {
	cases := []struct{ total, part, whole, want int64 }{
		{1000, 1, 3, 333},
		{1000, 2, 3, 667},
		{5, 1, 2, 3},
		{1000, 3, 3, 1000},
		{1000, 4, 3, 1000},
		{1000, 0, 3, 0},
		{1000, 1, 0, 0},
		{0, 1, 3, 0},
	}
	for _, c := range cases {
		if got := ShareOf(c.total, c.part, c.whole); got != c.want {
			t.Errorf("ShareOf(%d, %d, %d) = %d, want %d", c.total, c.part, c.whole, got, c.want)
		}
	}
}

func TestPartialRefundTakesItsShareOfDiscountsAndNoShipping(t *testing.T) {
	// 300.00 of items, 30.00 of discounts, 40.00 shipping: 310.00 paid.
	order := Order{SubtotalSatang: 30000, DiscountSatang: 3000, ShippingCostSatang: 4000, TotalSatang: 31000}
	// A third of the items carries a third of the discount; shipping stays paid.
	if got := PartialRefundSatang(order, 10000); got != 9000 {
		t.Fatalf("refund for a third of the items = %d, want 9000", got)
	}
	// Never more than was paid, never negative.
	if got := PartialRefundSatang(order, 90000); got > order.TotalSatang {
		t.Fatalf("refund %d is over the order total", got)
	}
	if got := PartialRefundSatang(Order{SubtotalSatang: 100, DiscountSatang: 500, TotalSatang: 0}, 100); got != 0 {
		t.Fatalf("refund = %d, want 0", got)
	}
}
