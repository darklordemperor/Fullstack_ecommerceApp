package model

import "time"

const (
	// MaxPackingDays is the longest a shop may take to hand a parcel over.
	MaxPackingDays = 30
	// MaxDeliveryDays is the longest a parcel may be on its way.
	MaxDeliveryDays = 60
)

// DeliveryTimes is how many calendar days a shop needs to pack an order and
// its parcels are on their way. A MaxDays of 0 means the shop did not say.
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

// DeliveryEstimate is the first and last Bangkok day an order should arrive;
// both are empty when the shop did not say how long it takes.
type DeliveryEstimate struct {
	From  string
	Until string
}

// Estimate is for an order placed at now. A shop on holiday starts packing on
// the day it is back.
func (t DeliveryTimes) Estimate(now time.Time, holidayUntil string) DeliveryEstimate {
	if t.MaxDays <= 0 {
		return DeliveryEstimate{}
	}
	start, err := time.Parse(bangkokDayLayout, max(BangkokDay(now), holidayUntil))
	if err != nil {
		return DeliveryEstimate{}
	}
	day := func(days int) string { return start.AddDate(0, 0, t.PackingDays+days).Format(bangkokDayLayout) }
	return DeliveryEstimate{From: day(t.MinDays), Until: day(t.MaxDays)}
}
