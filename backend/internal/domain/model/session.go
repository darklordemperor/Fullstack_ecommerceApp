package model

import (
	"slices"
	"strings"
	"time"
)

// Session is one signed-in device or browser: everything since one sign-in,
// however often its tokens were renewed.
type Session struct {
	ID ID `json:"id"`
	// Device is the model or browser it signed in with, empty when unknown.
	Device     string    `json:"device"`
	SignedInAt time.Time `json:"signed_in_at"`
	// LastUsedAt is when its tokens were last renewed, which an active device
	// does every few minutes.
	LastUsedAt time.Time `json:"last_used_at"`
	Current    bool      `json:"current"`
}

// EndedSession is a session signed out from another device. Its access token
// is refused from then on, though it has not expired.
type EndedSession struct {
	ID ID        `json:"id"`
	At time.Time `json:"at"`
}

// SessionEnded reports whether the user signed the session out.
func (u *User) SessionEnded(id ID) bool {
	return !id.IsZero() && slices.ContainsFunc(u.EndedSessions, func(ended EndedSession) bool { return ended.ID == id })
}

// deviceNameMaxLength bounds what a client can store as its name.
const deviceNameMaxLength = 60

// DeviceName is how a sign-in is listed: the name the app sent, else the
// browser and system read from the user agent. Empty when neither tells.
func DeviceName(name, userAgent string) string {
	name = strings.Join(strings.Fields(strings.Map(func(r rune) rune {
		if r < ' ' || r == 0x7f {
			return ' '
		}
		return r
	}, strings.ToValidUTF8(name, ""))), " ")
	if name != "" {
		if runes := []rune(name); len(runes) > deviceNameMaxLength {
			name = string(runes[:deviceNameMaxLength])
		}
		return name
	}
	browser := firstNamed(userAgent, [][2]string{
		// Edge and Opera also call themselves Chrome, and Chrome Safari.
		{"Edg", "Edge"}, {"OPR/", "Opera"}, {"Firefox/", "Firefox"}, {"FxiOS/", "Firefox"},
		{"Chrome/", "Chrome"}, {"CriOS/", "Chrome"}, {"Safari/", "Safari"},
	})
	system := firstNamed(userAgent, [][2]string{
		{"iPhone", "iPhone"}, {"iPad", "iPad"}, {"Android", "Android"},
		{"Windows", "Windows"}, {"Mac OS X", "macOS"}, {"Linux", "Linux"},
	})
	if browser == "" || system == "" {
		return browser
	}
	return browser + ", " + system
}

func firstNamed(userAgent string, names [][2]string) string {
	for _, name := range names {
		if strings.Contains(userAgent, name[0]) {
			return name[1]
		}
	}
	return ""
}
