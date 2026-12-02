package model

import "testing"

func TestParseUserStatusFilter(t *testing.T) {
	cases := []struct {
		raw  string
		want UserStatusFilter
		ok   bool
	}{
		{raw: "", want: UserStatusAll, ok: true},
		{raw: "all", want: UserStatusAll, ok: true},
		{raw: " Active ", want: UserStatusActive, ok: true},
		{raw: "BANNED", want: UserStatusBanned, ok: true},
		{raw: "admin", want: UserStatusAdmin, ok: true},
		{raw: "seller", want: UserStatusAll, ok: false},
		{raw: "active,banned", want: UserStatusAll, ok: false},
	}
	for _, tc := range cases {
		got, ok := ParseUserStatusFilter(tc.raw)
		if got != tc.want || ok != tc.ok {
			t.Errorf("ParseUserStatusFilter(%q) = %q, %v; want %q, %v", tc.raw, got, ok, tc.want, tc.ok)
		}
	}
}
