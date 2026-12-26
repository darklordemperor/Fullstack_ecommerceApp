package model

import "time"

// Account code purposes. One active code exists per user and purpose.
const (
	AccountCodePasswordReset     = "password_reset"
	AccountCodeEmailVerification = "email_verification"
)

// AccountCode is a short-lived one-time code sent by email. Only an HMAC of
// the code is stored, so a database read does not reveal usable codes.
type AccountCode struct {
	ID      ID     `json:"-"`
	UserID  ID     `json:"-"`
	Purpose string `json:"-"`
	// Email is the new address an email change is for; empty otherwise.
	Email     string    `json:"-"`
	CodeHash  string    `json:"-"`
	Attempts  int       `json:"-"`
	ExpiresAt time.Time `json:"-"`
	CreatedAt time.Time `json:"-"`
}

// EmailMessage is a plain-text transactional email.
type EmailMessage struct {
	To      string
	Subject string
	Text    string
}

// ForgotPasswordRequest starts a password reset by email.
type ForgotPasswordRequest struct {
	Email string `json:"email"`
}

// ResetPasswordRequest completes a reset with the emailed code.
type ResetPasswordRequest struct {
	Email       string `json:"email"`
	Code        string `json:"code"`
	NewPassword string `json:"new_password"`
}

// VerifyEmailRequest confirms the signed-in user's email address.
type VerifyEmailRequest struct {
	Code string `json:"code"`
}
