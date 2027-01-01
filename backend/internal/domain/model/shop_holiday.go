package model

import (
	"slices"
	"time"
)

const (
	// MaxShopHolidayDays is how far ahead a shop's return date may be.
	MaxShopHolidayDays = 90
	// MaxShopHolidayMessage is the longest message, in characters.
	MaxShopHolidayMessage = 200
	bangkokDayLayout      = "2006-01-02"
)

var bangkok = time.FixedZone("Asia/Bangkok", 7*60*60)

// ShopHolidayRequest closes a shop until its return date: from that Bangkok
// day on it takes orders again.
type ShopHolidayRequest struct {
	Until   string `json:"until"`
	Message string `json:"message"`
}

// BangkokDay is the calendar day in Thailand, YYYY-MM-DD.
func BangkokDay(at time.Time) string { return at.In(bangkok).Format(bangkokDayLayout) }

// ValidHolidayUntil reports whether until is a day from tomorrow on, at most
// MaxShopHolidayDays ahead.
func ValidHolidayUntil(until string, now time.Time) bool {
	if _, err := time.Parse(bangkokDayLayout, until); err != nil {
		return false
	}
	return until > BangkokDay(now) && until <= BangkokDay(now.AddDate(0, 0, MaxShopHolidayDays))
}

// WithCurrentHoliday drops a holiday and days off that are over, so readers
// never see one.
func (p SellerProfile) WithCurrentHoliday(now time.Time) SellerProfile {
	if p.HolidayUntil <= BangkokDay(now) {
		p.HolidayUntil, p.HolidayMessage = "", ""
	}
	p.ClosedDates = slices.DeleteFunc(slices.Clone(p.ClosedDates), func(date string) bool {
		return date < BangkokDay(now)
	})
	return p
}
