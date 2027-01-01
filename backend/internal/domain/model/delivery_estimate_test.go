package model

import (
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
		want    DeliveryEstimate
	}{
		"counts from the Bangkok day, over the new year": {times, "", DeliveryEstimate{"2027-01-03", "2027-01-05"}},
		"a shop on holiday starts when it is back":       {times, "2027-01-10", DeliveryEstimate{"2027-01-13", "2027-01-15"}},
		"a holiday that is over changes nothing":         {times, "2026-12-01", DeliveryEstimate{"2027-01-03", "2027-01-05"}},
		"no times, no promise":                           {DeliveryTimes{}, "2027-01-10", DeliveryEstimate{}},
	} {
		if got := test.times.Estimate(now, test.holiday); got != test.want {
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
