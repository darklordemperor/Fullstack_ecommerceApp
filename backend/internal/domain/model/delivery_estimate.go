package model

import "time"

const (
	// MaxPackingDays is the longest a shop may take to hand a parcel over.
	MaxPackingDays = 30
	// MaxDeliveryDays is the longest a parcel may be on its way.
	MaxDeliveryDays = 60
)

// DeliveryTimes is how many working days a shop needs to pack an order and how
// many calendar days its parcels are on their way. A MaxDays of 0 means the shop did not say.
type DeliveryTimes struct {
	PackingDays int
	MinDays     int
	MaxDays     int
}

// Valid accepts times within the limits, and all zeros to take them back.
func (t DeliveryTimes) Valid() bool {
	if t == (DeliveryTimes{}) {
		return true
	}
	return t.PackingDays >= 0 && t.PackingDays <= MaxPackingDays &&
		t.MinDays >= 1 && t.MinDays <= t.MaxDays && t.MaxDays <= MaxDeliveryDays
}

// DeliveryEstimate is the Bangkok day a shop should hand an order over, and the
// first and last day it should arrive; all are empty when the shop did not say how long it takes.
type DeliveryEstimate struct {
	ShipBy string
	From   string
	Until  string
}

// Estimate is for an order placed at now. A shop on holiday starts packing on
// the day it is back, and its days off do not count as packing days; parcels
// travel every day.
func (t DeliveryTimes) Estimate(now time.Time, holidayUntil string, off ShopDaysOff) DeliveryEstimate {
	if t.MaxDays <= 0 {
		return DeliveryEstimate{}
	}
	start, err := time.Parse(bangkokDayLayout, max(BangkokDay(now), holidayUntil))
	if err != nil {
		return DeliveryEstimate{}
	}
	packed := off.packedBy(start, t.PackingDays)
	day := func(days int) string { return packed.AddDate(0, 0, days).Format(bangkokDayLayout) }
	return DeliveryEstimate{ShipBy: day(0), From: day(t.MinDays), Until: day(t.MaxDays)}
}
