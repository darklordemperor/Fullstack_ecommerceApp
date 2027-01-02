package model

// OrderLineRef names one line of an order.
type OrderLineRef struct {
	ProductID string `json:"product_id"`
	VariantID string `json:"variant_id"`
}

// Names says whether the reference means this line.
func (r OrderLineRef) Names(line CartItem) bool {
	return line.ProductID.Hex() == r.ProductID && line.VariantID == r.VariantID
}

// SplitLines moves whole lines of a paid order into an order of their own,
// which its shop then cancels. Both together cost what the order cost: the
// split takes its share of the discounts, the rest keeps the shipping fee and
// what rounding leaves. The points it takes are whole ones, so that giving
// them back never returns more than were spent. ok is false when a line is
// not in the order, no line would be left, or nothing was paid for the lines.
func (o Order) SplitLines(lines []OrderLineRef) (rest, split Order, ok bool) {
	rest, split = o, o
	rest.Items, split.Items = nil, nil
	found := map[OrderLineRef]bool{}
	for _, item := range o.Items {
		ref := OrderLineRef{ProductID: item.ProductID.Hex(), VariantID: item.VariantID}
		if containsLine(lines, item) {
			found[ref] = true
			split.Items = append(split.Items, item)
			continue
		}
		rest.Items = append(rest.Items, item)
	}
	for _, line := range lines {
		if !found[line] {
			return Order{}, Order{}, false
		}
	}
	if len(split.Items) == 0 || len(rest.Items) == 0 {
		return Order{}, Order{}, false
	}
	var part int64
	for _, item := range split.Items {
		part += item.LineTotalSatang()
	}
	share := func(amount int64) int64 { return ShareOf(amount, part, o.SubtotalSatang) }

	split.ID, split.SplitFrom = NewID(), o.ID
	split.SubtotalSatang, split.ShippingCostSatang = part, 0
	split.SellerDiscountSatang = share(o.SellerDiscountSatang)
	split.PointsDiscountSatang = share(o.PointsDiscountSatang) / PointSatang * PointSatang
	split.PlatformDiscountSatang = share(o.PlatformDiscountSatang-o.PointsDiscountSatang) + split.PointsDiscountSatang
	split.DiscountSatang = split.SellerDiscountSatang + split.PlatformDiscountSatang
	split.TotalSatang = part - split.DiscountSatang
	split.Total = float64(split.TotalSatang) / 100
	split.CouponApplications = make([]OrderCouponApplication, len(o.CouponApplications))
	rest.CouponApplications = make([]OrderCouponApplication, len(o.CouponApplications))
	for i, coupon := range o.CouponApplications {
		split.CouponApplications[i], rest.CouponApplications[i] = coupon, coupon
		split.CouponApplications[i].DiscountSatang = share(coupon.DiscountSatang)
		rest.CouponApplications[i].DiscountSatang -= split.CouponApplications[i].DiscountSatang
	}
	// The parcel is the rest's alone.
	split.ShipBy, split.ShipAlert, split.EstimatedDeliveryFrom, split.EstimatedDeliveryUntil = "", "", "", ""

	rest.SubtotalSatang -= part
	rest.SellerDiscountSatang -= split.SellerDiscountSatang
	rest.PlatformDiscountSatang -= split.PlatformDiscountSatang
	rest.PointsDiscountSatang -= split.PointsDiscountSatang
	rest.DiscountSatang -= split.DiscountSatang
	rest.TotalSatang -= split.TotalSatang
	rest.Total = float64(rest.TotalSatang) / 100
	return rest, split, split.TotalSatang > 0 && rest.TotalSatang >= 0
}

func containsLine(lines []OrderLineRef, item CartItem) bool {
	for _, line := range lines {
		if line.Names(item) {
			return true
		}
	}
	return false
}
