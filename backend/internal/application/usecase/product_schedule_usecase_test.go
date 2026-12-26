package usecase

import (
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
)

func TestProductPublishTimeIsWithinNinetyDays(t *testing.T) {
	now := time.Date(2026, 12, 26, 12, 0, 0, 0, time.UTC)
	for _, tt := range []struct {
		name  string
		after time.Duration
		valid bool
	}{
		{"now", 0, false},
		{"in the past", -time.Hour, false},
		{"in a minute", time.Minute, true},
		{"after ninety days", 90 * 24 * time.Hour, true},
		{"later than that", 90*24*time.Hour + time.Second, false},
	} {
		at := now.Add(tt.after)
		if err := checkPublishTime(&at, now); errors.Is(err, domain.ErrInvalidPublishTime) == tt.valid {
			t.Errorf("%s: err %v, want valid %v", tt.name, err, tt.valid)
		}
	}
	if err := checkPublishTime(nil, now); err != nil {
		t.Errorf("no time is fine, got %v", err)
	}
}
