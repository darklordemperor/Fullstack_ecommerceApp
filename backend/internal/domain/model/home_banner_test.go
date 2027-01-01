package model

import (
	"testing"
	"time"
)

func TestHomeBannerShowsAt(t *testing.T) {
	now := time.Date(2027, 1, 2, 12, 0, 0, 0, time.UTC)
	before, after := now.Add(-time.Hour), now.Add(time.Hour)
	for name, test := range map[string]struct {
		starts, ends *time.Time
		want         bool
	}{
		"always":           {nil, nil, true},
		"running":          {&before, &after, true},
		"starts right now": {&now, nil, true},
		"planned":          {&after, nil, false},
		"over":             {nil, &before, false},
		"ends right now":   {nil, &now, false},
	} {
		if got := (HomeBanner{StartsAt: test.starts, EndsAt: test.ends}).ShowsAt(now); got != test.want {
			t.Errorf("%s: %v", name, got)
		}
	}
}
