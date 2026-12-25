package model

import (
	"time"
)

type User struct {
	ID             ID        `json:"id"`
	Name           string    `json:"name"`
	Lastname       string    `json:"lastname"`
	Age            int       `json:"age"`
	Gender         string    `json:"gender,omitempty"`
	Email          string    `json:"email"`
	Password       string    `json:"-"`
	Role           []string  `json:"role"`
	Banned         bool      `json:"banned"`
	Address        string    `json:"address,omitempty"`
	ProfileImage   string    `json:"profile_image,omitempty"`
	ShopName       string    `json:"shop_name,omitempty"`
	ShopLocation   string    `json:"shop_location,omitempty"`
	TaxPayerNumber string    `json:"tax_payer_number,omitempty"`
	SellerStatus   string    `json:"seller_status,omitempty"`
	CreatedAt      time.Time `json:"created_at"`
	UpdatedAt      time.Time `json:"-"`
	// PasswordChangedAt invalidates access tokens issued before the last
	// password change. It is security state and is never serialized.
	PasswordChangedAt *time.Time `json:"-"`
	// Addresses is the embedded address book. It holds phone numbers, so it is
	// served only by the address-book endpoints, never with the user record.
	// Address above mirrors the default entry for older clients.
	Addresses []Address `json:"-"`
	// EmailVerified is set after the user enters a code sent to Email (or
	// resets their password by email). Seller applications require it.
	EmailVerified   bool       `json:"email_verified"`
	EmailVerifiedAt *time.Time `json:"-"`
	// DeletedAt marks an account the user deleted. Its personal data has been
	// erased or anonymized; the record stays so orders keep a valid owner.
	DeletedAt *time.Time `json:"deleted_at,omitempty"`
	// Consents holds the current privacy-policy and marketing consents.
	Consents []Consent `json:"consents,omitempty"`
	// EndedSessions are the sign-ins signed out from another device lately.
	EndedSessions []EndedSession `json:"-"`
	// KnownDevices are those the account signed in with, latest first.
	KnownDevices []KnownDevice `json:"-"`
}

// DeleteAccountRequest confirms account deletion with the current password.
type DeleteAccountRequest struct {
	Password string `json:"password"`
}

// ChangePasswordRequest is an authenticated user's own password change.
type ChangePasswordRequest struct {
	CurrentPassword string `json:"current_password"`
	NewPassword     string `json:"new_password"`
	// Device lists the new sign-in; it comes from the request's headers.
	Device string `json:"-"`
}

type RegisterRequest struct {
	Name            string `json:"name"`
	Lastname        string `json:"lastname"`
	Age             int    `json:"age"`
	Gender          string `json:"gender"`
	Email           string `json:"email"`
	Address         string `json:"address"`
	ProfileImage    string `json:"profile_image"`
	Password        string `json:"password"`
	ConfirmPassword string `json:"confirm_password"`
	// AcceptPrivacyPolicy and PrivacyPolicyVersion record acceptance of the
	// policy text the client showed; the version must be current.
	AcceptPrivacyPolicy  bool   `json:"accept_privacy_policy"`
	PrivacyPolicyVersion string `json:"privacy_policy_version"`
	// MarketingOptIn is optional consent to marketing messages.
	MarketingOptIn bool `json:"marketing_opt_in"`
}

type LoginRequest struct {
	Email    string `json:"email"`
	Password string `json:"password"`
	// TwoFactorCode is an authenticator or recovery code, for accounts that
	// answered two_factor_required.
	TwoFactorCode string `json:"two_factor_code"`
}

type UpdateProfileRequest struct {
	Name         string `json:"name"`
	Lastname     string `json:"lastname"`
	Age          int    `json:"age"`
	Gender       string `json:"gender"`
	Address      string `json:"address"`
	ProfileImage string `json:"profile_image"`
}

type SellerApplyRequest struct {
	ShopName       string `json:"shop_name"`
	ShopLocation   string `json:"shop_location"`
	TaxPayerNumber string `json:"tax_payer_number"`
}
