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
}
