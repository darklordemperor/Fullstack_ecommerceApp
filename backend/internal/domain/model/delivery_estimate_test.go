package model

import (
	"slices"
	"testing"
	"time"
)

func TestDeliveryEstimate(t *testing.T) {
	// 18:30 UTC is already the next day in Bangkok.
	now := time.Date(2026, 12, 30, 18, 30, 0, 0, time.UTC)
	times := DeliveryTimes{PackingDays: 1, MinDays: 2, MaxDays: 4}
	for name, test := range map[string]struct {
		times   DeliveryTimes
		holiday string
		off     ShopDaysOff
		want    DeliveryEstimate
	}{
		"counts from the Bangkok day, over the new year": {times, "", ShopDaysOff{}, DeliveryEstimate{"2027-01-01", "2027-01-03", "2027-01-05"}},
		"a shop on holiday starts when it is back":       {times, "2027-01-10", ShopDaysOff{}, DeliveryEstimate{"2027-01-11", "2027-01-13", "2027-01-15"}},
		"a holiday that is over changes nothing":         {times, "2026-12-01", ShopDaysOff{}, DeliveryEstimate{"2027-01-01", "2027-01-03", "2027-01-05"}},
		// The 31st is a Thursday: packed on Monday the 4th.
		"days off are no packing days": {
			times, "", ShopDaysOff{Weekdays: []int{6, 7}, Dates: []string{"2027-01-01"}},
			DeliveryEstimate{"2027-01-04", "2027-01-06", "2027-01-08"},
		},
		"parcels travel on days off": {
			times, "", ShopDaysOff{Dates: []string{"2027-01-02", "2027-01-03"}},
			DeliveryEstimate{"2027-01-01", "2027-01-03", "2027-01-05"},
		},
		"packed the same day, unless the shop is off": {
			DeliveryTimes{PackingDays: 0, MinDays: 1, MaxDays: 1}, "", ShopDaysOff{Weekdays: []int{4}},
			DeliveryEstimate{"2027-01-01", "2027-01-02", "2027-01-02"},
		},
		"back from a holiday on a day off": {
			DeliveryTimes{PackingDays: 0, MinDays: 1, MaxDays: 1}, "2027-01-10", ShopDaysOff{Weekdays: []int{7}},
			DeliveryEstimate{"2027-01-11", "2027-01-12", "2027-01-12"},
		},
		"no times, no promise": {DeliveryTimes{}, "2027-01-10", ShopDaysOff{}, DeliveryEstimate{}},
	} {
		if got := test.times.Estimate(now, test.holiday, test.off); got != test.want {
			t.Errorf("%s: %+v, want %+v", name, got, test.want)
		}
	}
}

func TestDeliveryTimesValid(t *testing.T) {
	for times, want := range map[DeliveryTimes]bool{
		{}:           true,
		{0, 1, 1}:    true,
		{30, 60, 60}: true,
		{31, 1, 2}:   false,
		{-1, 1, 2}:   false,
		{1, 0, 2}:    false,
		{1, 3, 2}:    false,
		{1, 1, 61}:   false,
		{2, 0, 0}:    false,
	} {
		if times.Valid() != want {
			t.Errorf("%+v valid = %v", times, !want)
		}
	}
}

func TestShopDaysOffNormalized(t *testing.T) {
	now := time.Date(2027, 1, 1, 12, 0, 0, 0, time.UTC)
	got, ok := ShopDaysOff{
		Weekdays: []int{7, 6, 7}, Dates: []string{"2027-04-13", "2026-12-31", "2027-01-01", "2027-04-13"},
	}.Normalized(now)
	if !ok || !slices.Equal(got.Weekdays, []int{6, 7}) || !slices.Equal(got.Dates, []string{"2027-01-01", "2027-04-13"}) {
		t.Fatalf("normalized = %+v, %v", got, ok)
	}
	tooMany := make([]string, MaxClosedDates+1)
	for i := range tooMany {
		tooMany[i] = BangkokDay(now.AddDate(0, 0, i))
	}
	for name, off := range map[string]ShopDaysOff{
		"no day left":       {Weekdays: []int{1, 2, 3, 4, 5, 6, 7}},
		"no such weekday":   {Weekdays: []int{0}},
		"no such date":      {Dates: []string{"2027-02-30"}},
		"too far ahead":     {Dates: []string{"2028-06-01"}},
		"too many dates":    {Dates: tooMany},
		"not a date at all": {Dates: []string{"Songkran"}},
	} {
		if _, ok := off.Normalized(now); ok {
			t.Errorf("%s was accepted", name)
		}
	}
}
