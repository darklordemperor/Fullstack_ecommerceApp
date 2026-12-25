package model

import (
	"slices"
	"time"
)

// Consent purposes recorded on a user.
const (
	// ConsentPrivacyPolicy records that the user accepted a privacy policy
	// version. It is required to register and cannot be withdrawn on its
	// own: withdrawing means deleting the account.
	ConsentPrivacyPolicy = "privacy_policy"
	// ConsentMarketing is optional, off unless the user opts in, and can be
	// withdrawn at any time.
	ConsentMarketing = "marketing"
)

// PrivacyPolicyVersion identifies the privacy policy text clients show.
// Registration must accept exactly this version; when the policy changes,
// bump it so existing users are asked to accept the new text.
const PrivacyPolicyVersion = "2026-12-25.2"

// Consent is the current state of one purpose for a user: the latest grant
// or withdrawal, with the policy version it was given under.
type Consent struct {
	Purpose   string    `json:"purpose"`
	Version   string    `json:"version"`
	Granted   bool      `json:"granted"`
	UpdatedAt time.Time `json:"updated_at"`
}

// ConsentState is the GET/PUT /users/me/consents response.
type ConsentState struct {
	// PrivacyPolicyVersion is the version the user must accept.
	PrivacyPolicyVersion string `json:"privacy_policy_version"`
	// PrivacyPolicyAccepted reports whether the user accepted that version.
	PrivacyPolicyAccepted bool      `json:"privacy_policy_accepted"`
	Marketing             bool      `json:"marketing"`
	Consents              []Consent `json:"consents"`
}

// UpdateConsentsRequest changes the signed-in user's consents. Both fields
// are optional, but at least one must be present.
type UpdateConsentsRequest struct {
	// AcceptPrivacyPolicyVersion accepts the current policy; it must equal
	// PrivacyPolicyVersion.
	AcceptPrivacyPolicyVersion string `json:"accept_privacy_policy_version"`
	Marketing                  *bool  `json:"marketing"`
}

// RegistrationConsents records acceptance of the current privacy policy and
// the marketing choice (off unless the user opted in) for a new account.
func RegistrationConsents(marketing bool, at time.Time) []Consent {
	return []Consent{
		{Purpose: ConsentPrivacyPolicy, Version: PrivacyPolicyVersion, Granted: true, UpdatedAt: at},
		{Purpose: ConsentMarketing, Version: PrivacyPolicyVersion, Granted: marketing, UpdatedAt: at},
	}
}

// FindConsent returns the user's consent for purpose, if recorded.
func FindConsent(consents []Consent, purpose string) (Consent, bool) {
	index := slices.IndexFunc(consents, func(c Consent) bool { return c.Purpose == purpose })
	if index < 0 {
		return Consent{}, false
	}
	return consents[index], true
}

// NewConsentState summarizes consents against the current policy version.
func NewConsentState(consents []Consent) ConsentState {
	if consents == nil {
		consents = []Consent{}
	}
	policy, _ := FindConsent(consents, ConsentPrivacyPolicy)
	marketing, _ := FindConsent(consents, ConsentMarketing)
	return ConsentState{
		PrivacyPolicyVersion:  PrivacyPolicyVersion,
		PrivacyPolicyAccepted: policy.Granted && policy.Version == PrivacyPolicyVersion,
		Marketing:             marketing.Granted,
		Consents:              consents,
	}
}
