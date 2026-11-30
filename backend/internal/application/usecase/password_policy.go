package usecase

import (
	"unicode"

	"ecommerce/backend/internal/domain"
)

const (
	// PasswordMinLength is the minimum customer password length in characters.
	PasswordMinLength = 8
	// PasswordMaxBytes is bcrypt's input limit; longer input would be rejected
	// by bcrypt, so the policy rejects it with a clear validation message.
	PasswordMaxBytes = 72
)

// ValidatePassword enforces the customer password policy: 8 or more
// characters, at most 72 bytes, and at least one letter and one digit. Any
// other characters (upper case, symbols, spaces, Thai letters) are allowed.
// Admin accounts keep their stricter rule in validAdminAccount.
func ValidatePassword(password string) error {
	if len(password) > PasswordMaxBytes {
		return domain.ErrWeakPassword
	}
	var count int
	var letter, digit bool
	for _, value := range password {
		count++
		letter = letter || unicode.IsLetter(value)
		digit = digit || unicode.IsDigit(value)
	}
	if count < PasswordMinLength || !letter || !digit {
		return domain.ErrWeakPassword
	}
	return nil
}
