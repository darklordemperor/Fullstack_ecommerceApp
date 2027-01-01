package model

import "testing"

func TestPointsForOrder(t *testing.T) {
	// 300.00 of products, 30.00 off with a voucher and 20.00 with points.
	order := Order{
		Status: OrderStatusDelivered, PaymentStatus: PaymentStatusPaid, SubtotalSatang: 30_000,
		DiscountSatang: 5_000, PointsDiscountSatang: 2_000, ShippingCostSatang: 10_000,
	}
	check := func(name string, order Order, earned, returned int) {
		t.Helper()
		if e, r := PointsForOrder(order); e != earned || r != returned {
			t.Errorf("%s = %d earned, %d returned; want %d, %d", name, e, r, earned, returned)
		}
	}
	check("paid", order, 2, 0)
	partly := order
	partly.RefundedItemsSatang, partly.RefundedSatang = 10_000, 8_333
	check("a third returned", partly, 1, 6)
	refunded := order
	refunded.Status, refunded.PaymentStatus = OrderStatusRefunded, PaymentStatusRefunded
	check("refunded", refunded, 0, 20)
	unpaid := order
	unpaid.PaymentStatus = PaymentStatusFailed
	check("never paid", unpaid, 0, 0)
}

func TestSplitPointsAddsUp(t *testing.T) {
	orders := []Order{
		{SubtotalSatang: 10_000, DiscountSatang: 1_000, TotalSatang: 9_000, SellerDiscountSatang: 1_000},
		{SubtotalSatang: 3_333, TotalSatang: 3_333}, {SubtotalSatang: 1, TotalSatang: 1},
	}
	SplitPoints(orders, 5_000)
	var sum int64
	for _, order := range orders {
		sum += order.PointsDiscountSatang
		if order.TotalSatang < 0 || order.TotalSatang != order.SubtotalSatang-order.DiscountSatang ||
			order.DiscountSatang != order.SellerDiscountSatang+order.PlatformDiscountSatang {
			t.Errorf("order = %+v", order)
		}
	}
	if sum != 5_000 {
		t.Errorf("shared %d", sum)
	}
	if got := MaxPoints(12_334); got != 61 {
		t.Errorf("most points = %d", got)
	}
}
