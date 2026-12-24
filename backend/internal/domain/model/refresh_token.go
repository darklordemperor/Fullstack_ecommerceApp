package model

import (
	"time"
)

// RefreshToken is the server-side record of an issued refresh token. Only the
// SHA-256 hash of the token is persisted, so a database leak never exposes a
// usable token. Rotation flips Revoked on the old record each time it is
// exchanged, which also lets us detect reuse of a stolen token.
type RefreshToken struct {
	ID        ID        `json:"-"`
	UserID    ID        `json:"-"`
	TokenHash string    `json:"-"`
	ExpiresAt time.Time `json:"-"`
	Revoked   bool      `json:"-"`
	CreatedAt time.Time `json:"-"`
	// SessionID, Device and SignedInAt pass from a token to the one that
	// replaces it. Tokens from before sessions were listed have none.
	SessionID  ID        `json:"-"`
	Device     string    `json:"-"`
	SignedInAt time.Time `json:"-"`
}

// Session is the sign-in the token belongs to. A token without one starts
// its own.
func (t RefreshToken) Session() Session {
	session := Session{ID: t.SessionID, Device: t.Device, SignedInAt: t.SignedInAt, LastUsedAt: t.CreatedAt}
	if session.ID.IsZero() {
		session.ID, session.SignedInAt = t.ID, t.CreatedAt
	}
	return session
}
