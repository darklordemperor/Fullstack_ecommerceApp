package model

import "time"

const (
	// ChatAutoReplyMaxLength is the longest automatic answer, in characters.
	ChatAutoReplyMaxLength = 300
	// ChatAutoReplyPause is how long a conversation gets no second one.
	ChatAutoReplyPause = 12 * time.Hour
	chatHourLayout     = "15:04"
)

// ChatAutoReply is what a shop answers by itself while nobody is there:
// outside its hours, on its days off and on holiday.
type ChatAutoReply struct {
	Enabled bool   `json:"enabled"`
	Text    string `json:"text"`
	// Opens and Closes are times of day in Bangkok, HH:MM.
	Opens  string `json:"opens"`
	Closes string `json:"closes"`
}

// DefaultChatAutoReply is what a shop that saved nothing starts from.
func DefaultChatAutoReply() ChatAutoReply { return ChatAutoReply{Opens: "09:00", Closes: "18:00"} }

// ValidHours reports whether the shop opens before it closes on the same day.
func (r ChatAutoReply) ValidHours() bool {
	for _, hour := range []string{r.Opens, r.Closes} {
		if _, err := time.Parse(chatHourLayout, hour); err != nil || len(hour) != len(chatHourLayout) {
			return false
		}
	}
	return r.Opens < r.Closes
}

// Away reports whether nobody at the shop answers now.
func (r ChatAutoReply) Away(now time.Time, shop SellerProfile) bool {
	local := now.In(bangkok)
	hour := local.Format(chatHourLayout)
	return hour < r.Opens || hour >= r.Closes ||
		shop.DaysOff().On(local) || shop.HolidayUntil > BangkokDay(now)
}
