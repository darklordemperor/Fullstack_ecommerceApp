package model

import (
	"slices"
	"time"
)

const (
	// MaxClosedDates is how many single days off a shop may plan.
	MaxClosedDates = 60
	// MaxClosedDateAhead is how many days ahead they may be.
	MaxClosedDateAhead = 366
)

// ShopDaysOff are the days a shop packs nothing. It still takes orders then;
// a shop that does not is on holiday.
type ShopDaysOff struct {
	// Weekdays are 1 (Monday) to 7 (Sunday).
	Weekdays []int
	// Dates are Bangkok days, YYYY-MM-DD.
	Dates []string
}

// Normalized sorts the days, drops repeats and dates that are over, and
// reports false when a day is not one or nothing is left to work on.
func (d ShopDaysOff) Normalized(now time.Time) (ShopDaysOff, bool) {
	weekdays := slices.Compact(slices.Sorted(slices.Values(d.Weekdays)))
	if len(weekdays) > 6 {
		return ShopDaysOff{}, false
	}
	for _, day := range weekdays {
		if day < 1 || day > 7 {
			return ShopDaysOff{}, false
		}
	}
	today, last := BangkokDay(now), BangkokDay(now.AddDate(0, 0, MaxClosedDateAhead))
	dates := []string{}
	for _, date := range slices.Compact(slices.Sorted(slices.Values(d.Dates))) {
		if _, err := time.Parse(bangkokDayLayout, date); err != nil || date > last {
			return ShopDaysOff{}, false
		}
		if date >= today {
			dates = append(dates, date)
		}
	}
	return ShopDaysOff{Weekdays: weekdays, Dates: dates}, len(dates) <= MaxClosedDates
}

// On reports whether the shop is off on day.
func (d ShopDaysOff) On(day time.Time) bool {
	weekday := (int(day.Weekday())+6)%7 + 1
	return slices.Contains(d.Weekdays, weekday) ||
		slices.Contains(d.Dates, day.Format(bangkokDayLayout))
}

// packedBy is the day a shop that starts on start hands the parcel over after
// days working days.
func (d ShopDaysOff) packedBy(start time.Time, days int) time.Time {
	day := start
	// The limits above leave a working day within two months; the bound only
	// guards against stored days that break them.
	for range 2 * MaxClosedDateAhead {
		if days == 0 && !d.On(day) {
			break
		}
		day = day.AddDate(0, 0, 1)
		if days > 0 && !d.On(day) {
			days--
		}
	}
	return day
}
