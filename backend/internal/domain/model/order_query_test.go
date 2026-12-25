package model

import (
	"slices"
	"testing"
)

func TestParseOrderStatuses(t *testing.T) {
	tests := map[string]struct {
		want []string
		ok   bool
	}{
		"":                {nil, true},
		"paid":            {[]string{"paid"}, true},
		"paid,processing": {[]string{"paid", "processing"}, true},
		"paid,":           {nil, false},
		"lost":            {nil, false},
	}
	for raw, test := range tests {
		if got, ok := ParseOrderStatuses(raw); ok != test.ok || !slices.Equal(got, test.want) {
			t.Errorf("ParseOrderStatuses(%q) = %v, %v", raw, got, ok)
		}
	}
}
