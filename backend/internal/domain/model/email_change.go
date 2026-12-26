package model

import "strings"

// AccountCodeEmailChange is the purpose of the code mailed to a new address
// before the account moves to it.
const AccountCodeEmailChange = "email_change"

// NotificationTypeEmailChanged tells a user that their account signs in with
// another address now; data.email is that address, partly hidden. It is also
// mailed to the address before, if that one was confirmed.
const NotificationTypeEmailChanged = "email_changed"

// MaxEmailLength is the longest address an account can have.
const MaxEmailLength = 254

// ChangeEmailRequest asks for a code at the new address. The field is not
// called email: the limit on emailed codes would count per address instead of
// per account then, and guesses at the password would never run out.
type ChangeEmailRequest struct {
	NewEmail string `json:"new_email"`
	Password string `json:"password"`
}

// MaskEmail shows whose address it is to someone who knows it: the first
// letter and the domain.
func MaskEmail(email string) string {
	name, domain, found := strings.Cut(email, "@")
	if !found || name == "" {
		return "***"
	}
	return string([]rune(name)[:1]) + "***@" + domain
}
