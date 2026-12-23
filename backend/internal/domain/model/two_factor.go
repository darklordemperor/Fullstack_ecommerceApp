package model

import "time"

// TwoFactor is an administrator's two-step sign-in. It is security state:
// never serialized, exported or logged.
type TwoFactor struct {
	UserID ID
	// Secret is encrypted; empty until the first code was confirmed.
	Secret string
	// Pending is a new encrypted secret waiting for that first code.
	Pending string
	// LastStep is the time step of the last accepted code: a code works once.
	LastStep int64
	// RecoveryHashes are the unused one-time recovery codes.
	RecoveryHashes []string
	EnabledAt      *time.Time
}

func (t *TwoFactor) Enabled() bool { return t != nil && t.Secret != "" }

// TwoFactorStatus is what the owner sees.
type TwoFactorStatus struct {
	Enabled           bool       `json:"enabled"`
	EnabledAt         *time.Time `json:"enabled_at,omitempty"`
	RecoveryCodesLeft int        `json:"recovery_codes_left"`
}

// TwoFactorSetup is shown once, to enter into an authenticator app.
type TwoFactorSetup struct {
	Secret string `json:"secret"`
	URI    string `json:"otpauth_uri"`
}

// TwoFactorRequest carries what a two-step sign-in change needs: setup takes
// the password, enable the first code, disable both.
type TwoFactorRequest struct {
	CurrentPassword string `json:"current_password"`
	Code            string `json:"code"`
	Reason          string `json:"reason"`
}
