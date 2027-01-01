package model

import (
	"testing"
	"time"
)

func TestChatAutoReplyAway(t *testing.T) {
	reply := ChatAutoReply{Opens: "09:00", Closes: "18:00"}
	// 2027-01-01 is a Friday; Bangkok is seven hours ahead.
	at := func(hour, minute int) time.Time { return time.Date(2027, 1, 1, hour-7, minute, 0, 0, time.UTC) }
	for name, test := range map[string]struct {
		now  time.Time
		shop SellerProfile
		want bool
	}{
		"before opening":          {at(8, 59), SellerProfile{}, true},
		"opening":                 {at(9, 0), SellerProfile{}, false},
		"last minute":             {at(17, 59), SellerProfile{}, false},
		"closing":                 {at(18, 0), SellerProfile{}, true},
		"weekly day off":          {at(12, 0), SellerProfile{ClosedWeekdays: []int{5}}, true},
		"another day off":         {at(12, 0), SellerProfile{ClosedWeekdays: []int{6}}, false},
		"single day off":          {at(12, 0), SellerProfile{ClosedDates: []string{"2027-01-01"}}, true},
		"on holiday":              {at(12, 0), SellerProfile{HolidayUntil: "2027-01-02"}, true},
		"back from holiday today": {at(12, 0), SellerProfile{HolidayUntil: "2027-01-01"}, false},
	} {
		if got := reply.Away(test.now, test.shop); got != test.want {
			t.Errorf("%s: away = %v", name, got)
		}
	}
}

func TestChatAutoReplyHours(t *testing.T) {
	for hours, want := range map[[2]string]bool{
		{"09:00", "18:00"}: true, {"00:00", "23:59"}: true,
		{"18:00", "09:00"}: false, {"09:00", "09:00"}: false,
		{"9:00", "18:00"}: false, {"09:00", "24:00"}: false, {"", ""}: false,
	} {
		if got := (ChatAutoReply{Opens: hours[0], Closes: hours[1]}).ValidHours(); got != want {
			t.Errorf("%v valid = %v", hours, got)
		}
	}
}
