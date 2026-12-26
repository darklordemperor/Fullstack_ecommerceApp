package usecase

import (
	"context"
	"crypto/hmac"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"log/slog"
	"math/big"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

const (
	accountCodeTTL         = 10 * time.Minute
	accountCodeCooldown    = time.Minute
	accountCodeMaxAttempts = 5
	accountCodeDigits      = 6
)

// AccountUsecase owns emailed one-time codes: password reset for signed-out
// users, email verification and a new address for signed-in users.
//
// Codes are 6 random digits, valid for 10 minutes, usable once, and accept at
// most 5 guesses in total. Only HMAC-SHA256(secret, purpose|user|code) is
// stored: a plain hash of a 6-digit code could be reversed by trying all
// million values, the keyed hash cannot without the secret.
type AccountUsecase struct {
	users   domain.UserRepository
	codes   domain.AccountCodeRepository
	refresh domain.RefreshTokenRepository
	email   domain.EmailSender
	secret  []byte
	now     func() time.Time
	newCode func() (string, error)

	// For changing the address; see WithEmailChange.
	emails        domain.EmailChangeRepository
	notifications domain.NotificationRepository
	tx            domain.TransactionManager
}

func NewAccountUsecase(
	users domain.UserRepository,
	codes domain.AccountCodeRepository,
	refresh domain.RefreshTokenRepository,
	email domain.EmailSender,
	secret string,
) *AccountUsecase {
	return &AccountUsecase{
		users: users, codes: codes, refresh: refresh, email: email,
		secret:  []byte(secret),
		now:     func() time.Time { return time.Now().UTC() },
		newCode: randomCode,
	}
}

// RequestPasswordReset emails a reset code. It reports success for unknown,
// banned and rate-limited addresses alike, and does not surface delivery
// failures, so the response never reveals which emails have accounts.
// Only storage errors are returned.
func (u *AccountUsecase) RequestPasswordReset(ctx context.Context, email string) error {
	user, err := u.users.FindByEmail(ctx, strings.TrimSpace(email))
	if err != nil {
		return err
	}
	if user == nil || user.Banned {
		return nil
	}
	err = u.issue(ctx, user, model.AccountCodePasswordReset)
	if errors.Is(err, domain.ErrAccountCodeRecentlySent) {
		return nil
	}
	return err
}

// ResetPassword checks the emailed code, stores the new password, ends every
// session and marks the email verified (receiving the code proves control of
// the inbox). Unknown emails and wrong, expired or used-up codes all return
// ErrInvalidAccountCode.
func (u *AccountUsecase) ResetPassword(ctx context.Context, req model.ResetPasswordRequest) error {
	if err := ValidatePassword(req.NewPassword); err != nil {
		return err
	}
	user, err := u.users.FindByEmail(ctx, strings.TrimSpace(req.Email))
	if err != nil {
		return err
	}
	if user == nil || user.Banned {
		return domain.ErrInvalidAccountCode
	}
	if _, err := u.redeem(ctx, user, model.AccountCodePasswordReset, req.Code); err != nil {
		return err
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.NewPassword), bcrypt.DefaultCost)
	if err != nil {
		return err
	}
	// Same order as ChangePassword: end sessions first so a failure part-way
	// leaves the account signed out rather than reachable with old tokens.
	if err := u.refresh.DeleteAllForUser(ctx, user.ID); err != nil {
		return err
	}
	now := u.now()
	if err := u.users.UpdatePassword(ctx, user.ID, string(hash), now); err != nil {
		return err
	}
	if !user.EmailVerified {
		return u.users.MarkEmailVerified(ctx, user.ID, now)
	}
	return nil
}

// RequestEmailVerification emails a verification code to the signed-in user.
// Already-verified accounts get no email and no error.
func (u *AccountUsecase) RequestEmailVerification(ctx context.Context, userID model.ID) error {
	user, err := u.load(ctx, userID)
	if err != nil {
		return err
	}
	if user.EmailVerified {
		return nil
	}
	return u.issue(ctx, user, model.AccountCodeEmailVerification)
}

// VerifyEmail checks the code and marks the email verified.
func (u *AccountUsecase) VerifyEmail(ctx context.Context, userID model.ID, code string) (*model.User, error) {
	user, err := u.load(ctx, userID)
	if err != nil {
		return nil, err
	}
	if user.EmailVerified {
		return user, nil
	}
	if _, err := u.redeem(ctx, user, model.AccountCodeEmailVerification, code); err != nil {
		return nil, err
	}
	if err := u.users.MarkEmailVerified(ctx, user.ID, u.now()); err != nil {
		return nil, err
	}
	return u.load(ctx, userID)
}

// issue stores a fresh code and emails it, unless one was sent within the
// cooldown. A code is stored before sending so a delivered code always works.
func (u *AccountUsecase) issue(ctx context.Context, user *model.User, purpose string) error {
	return u.issueTo(ctx, user, purpose, "")
}

// issueTo mails the code to newEmail instead of the account's address when
// there is one, and ties the code to it.
func (u *AccountUsecase) issueTo(ctx context.Context, user *model.User, purpose, newEmail string) error {
	now := u.now()
	existing, err := u.codes.Find(ctx, user.ID, purpose)
	if err != nil {
		return err
	}
	if existing != nil && now.Sub(existing.CreatedAt) < accountCodeCooldown {
		return domain.ErrAccountCodeRecentlySent
	}
	code, err := u.newCode()
	if err != nil {
		return err
	}
	record := &model.AccountCode{
		UserID: user.ID, Purpose: purpose, Email: newEmail,
		CodeHash:  u.hash(purpose, user.ID, newEmail, code),
		ExpiresAt: now.Add(accountCodeTTL), CreatedAt: now,
	}
	if err := u.codes.Replace(ctx, record); err != nil {
		return err
	}
	message := accountCodeEmail(user.Email, purpose, code)
	if newEmail != "" {
		message = emailChangeCodeEmail(newEmail, code)
	}
	if err := u.email.Send(ctx, message); err != nil {
		if purpose == model.AccountCodePasswordReset {
			// Reporting this would reveal that the address has an account.
			slog.ErrorContext(ctx, "password reset email failed", "user_id", user.ID.Hex(), "error", err)
			return nil
		}
		return fmt.Errorf("send verification email: %w", err)
	}
	return nil
}

// redeem spends one attempt, compares in constant time and consumes the code
// on success. Any failure is ErrInvalidAccountCode.
func (u *AccountUsecase) redeem(
	ctx context.Context, user *model.User, purpose, code string,
) (*model.AccountCode, error) {
	code = strings.TrimSpace(code)
	stored, err := u.codes.Find(ctx, user.ID, purpose)
	if err != nil {
		return nil, err
	}
	if stored == nil || len(code) != accountCodeDigits {
		return nil, domain.ErrInvalidAccountCode
	}
	claimed, err := u.codes.ClaimAttempt(ctx, stored.ID, accountCodeMaxAttempts, u.now())
	if err != nil {
		return nil, err
	}
	if !claimed || !hmac.Equal([]byte(stored.CodeHash), []byte(u.hash(purpose, user.ID, stored.Email, code))) {
		return nil, domain.ErrInvalidAccountCode
	}
	consumed, err := u.codes.Consume(ctx, stored.ID)
	if err != nil {
		return nil, err
	}
	if !consumed {
		return nil, domain.ErrInvalidAccountCode
	}
	return stored, nil
}

func (u *AccountUsecase) hash(purpose string, userID model.ID, newEmail, code string) string {
	mac := hmac.New(sha256.New, u.secret)
	mac.Write([]byte(purpose + "|" + userID.Hex() + "|" + code))
	if newEmail != "" {
		mac.Write([]byte("|" + newEmail))
	}
	return hex.EncodeToString(mac.Sum(nil))
}

func (u *AccountUsecase) load(ctx context.Context, userID model.ID) (*model.User, error) {
	user, err := u.users.FindByID(ctx, userID)
	if err != nil {
		return nil, err
	}
	if user == nil {
		return nil, domain.ErrNotFound
	}
	return user, nil
}

// randomCode returns a uniformly random zero-padded 6-digit code.
func randomCode() (string, error) {
	n, err := rand.Int(rand.Reader, big.NewInt(1_000_000))
	if err != nil {
		return "", err
	}
	return fmt.Sprintf("%06d", n.Int64()), nil
}

// accountCodeEmail is bilingual because the API does not know the client's
// language when a signed-out user asks for a reset.
func accountCodeEmail(to, purpose, code string) model.EmailMessage {
	minutes := int(accountCodeTTL / time.Minute)
	if purpose == model.AccountCodePasswordReset {
		return model.EmailMessage{
			To:      to,
			Subject: "Password reset code / รหัสรีเซ็ตรหัสผ่าน",
			Text: fmt.Sprintf(
				"Your password reset code is %s. It expires in %d minutes.\n"+
					"If you did not ask to reset your password, ignore this email.\n\n"+
					"รหัสสำหรับรีเซ็ตรหัสผ่านของคุณคือ %s ใช้ได้ภายใน %d นาที\n"+
					"หากคุณไม่ได้ขอรีเซ็ตรหัสผ่าน ไม่ต้องดำเนินการใดๆ",
				code, minutes, code, minutes,
			),
		}
	}
	return model.EmailMessage{
		To:      to,
		Subject: "Verify your email / ยืนยันอีเมลของคุณ",
		Text: fmt.Sprintf(
			"Your email verification code is %s. It expires in %d minutes.\n\n"+
				"รหัสยืนยันอีเมลของคุณคือ %s ใช้ได้ภายใน %d นาที",
			code, minutes, code, minutes,
		),
	}
}
