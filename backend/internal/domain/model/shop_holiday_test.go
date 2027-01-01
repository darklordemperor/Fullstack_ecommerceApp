package model

import (
	"testing"
	"time"
)

func TestShopHolidayDays(t *testing.T) {
	// 23:30 UTC on the 24th is already the 25th in Thailand.
	now := time.Date(2026, 12, 24, 23, 30, 0, 0, time.UTC)
	for until, want := range map[string]bool{
		"2026-12-25": false, "2026-12-26": true, "2027-03-25": true, "2027-03-26": false,
		"": false, "26/12/2026": false, "2026-02-30": false,
	} {
		if got := ValidHolidayUntil(until, now); got != want {
			t.Errorf("ValidHolidayUntil(%q) = %v, want %v", until, got, want)
		}
	}
	closed := SellerProfile{HolidayUntil: "2026-12-26", HolidayMessage: "Back soon"}
	if got := closed.WithCurrentHoliday(now); got.HolidayUntil == "" || got.HolidayMessage == "" {
		t.Error("a running holiday must stay")
	}
	if got := closed.WithCurrentHoliday(now.AddDate(0, 0, 1)); got.HolidayUntil != "" || got.HolidayMessage != "" {
		t.Error("the shop is open again on its return date")
	}
}

func TestPastDaysOffAreNotRead(t *testing.T) {
	now := time.Date(2026, 12, 24, 23, 30, 0, 0, time.UTC)
	shop := SellerProfile{ClosedDates: []string{"2026-12-24", "2026-12-25"}}
	if got := shop.WithCurrentHoliday(now).ClosedDates; len(got) != 1 || got[0] != "2026-12-25" {
		t.Errorf("days off = %v", got)
	}
}
