package usecase

import (
	"context"
	"crypto/aes"
	"crypto/cipher"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"errors"
	"fmt"
	"strings"
	"time"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

const (
	twoFactorRecoveryCodes = 10
	// Wrong and right codes both count until one is accepted.
	twoFactorMaxAttempts   = 10
	twoFactorAttemptWindow = 15 * time.Minute
)

// TwoFactorUsecase adds a code from an authenticator app to an
// administrator's sign-in. Only the admin turns it on; an admin manager can
// turn it off for a colleague who lost their phone and recovery codes.
type TwoFactorUsecase struct {
	users   domain.UserRepository
	factors domain.TwoFactorRepository
	audit   domain.AdminOperationsRepository
	tx      domain.TransactionManager
	key     [sha256.Size]byte
	now     func() time.Time
}

// NewTwoFactorUsecase encrypts authenticator secrets with a key derived from
// secret. Changing secret makes them unreadable: recovery codes still work,
// and an admin manager can reset the others.
func NewTwoFactorUsecase(
	users domain.UserRepository,
	factors domain.TwoFactorRepository,
	audit domain.AdminOperationsRepository,
	tx domain.TransactionManager,
	secret string,
) *TwoFactorUsecase {
	return &TwoFactorUsecase{
		users: users, factors: factors, audit: audit, tx: tx,
		key: sha256.Sum256([]byte("two-factor|" + secret)), now: time.Now,
	}
}

// Check is the second step of a sign-in whose password was right. Accounts
// without two-step sign-in pass.
func (u *TwoFactorUsecase) Check(ctx context.Context, userID model.ID, code string) error {
	factor, err := u.factors.Find(ctx, userID)
	if err != nil {
		return fmt.Errorf("find two-step sign-in: %w", err)
	}
	if !factor.Enabled() {
		return nil
	}
	if strings.TrimSpace(code) == "" {
		return domain.ErrTwoFactorRequired
	}
	return u.verify(ctx, factor, code)
}

func (u *TwoFactorUsecase) Status(ctx context.Context, userID model.ID) (*model.TwoFactorStatus, error) {
	factor, err := u.factors.Find(ctx, userID)
	if err != nil {
		return nil, err
	}
	if !factor.Enabled() {
		return &model.TwoFactorStatus{}, nil
	}
	return &model.TwoFactorStatus{
		Enabled: true, EnabledAt: factor.EnabledAt, RecoveryCodesLeft: len(factor.RecoveryHashes),
	}, nil
}

// Setup makes a new secret. Sign-in does not ask for codes until Enable has
// seen one, so an abandoned setup locks nobody out.
func (u *TwoFactorUsecase) Setup(
	ctx context.Context, userID model.ID, password string,
) (*model.TwoFactorSetup, error) {
	user, err := u.confirmPassword(ctx, userID, password)
	if err != nil {
		return nil, err
	}
	if !hasRole(user.Role, roleAdmin) {
		return nil, domain.ErrForbidden
	}
	factor, err := u.factors.Find(ctx, userID)
	if err != nil {
		return nil, err
	}
	if factor.Enabled() {
		return nil, domain.ErrTwoFactorEnabled
	}
	secret := make([]byte, 20)
	if _, err := rand.Read(secret); err != nil {
		return nil, err
	}
	sealed, err := u.seal(userID, secret)
	if err != nil {
		return nil, err
	}
	if err := u.factors.SavePending(ctx, userID, sealed); err != nil {
		return nil, err
	}
	return &model.TwoFactorSetup{
		Secret: totpEncoding.EncodeToString(secret), URI: totpURI(secret, user.Email),
	}, nil
}

// Enable turns two-step sign-in on after the first right code and returns
// the recovery codes, which are never shown again.
func (u *TwoFactorUsecase) Enable(ctx context.Context, actor model.AdminActor, code string) ([]string, error) {
	user, err := u.users.FindByID(ctx, actor.ID)
	if err != nil {
		return nil, err
	}
	if user == nil || !hasRole(user.Role, roleAdmin) {
		return nil, domain.ErrForbidden
	}
	factor, err := u.factors.Find(ctx, actor.ID)
	if err != nil {
		return nil, err
	}
	if factor.Enabled() {
		return nil, domain.ErrTwoFactorEnabled
	}
	if factor == nil || factor.Pending == "" {
		return nil, domain.ErrTwoFactorInvalid
	}
	if err := u.claim(ctx, actor.ID); err != nil {
		return nil, err
	}
	secret, err := u.open(actor.ID, factor.Pending)
	if err != nil {
		return nil, err
	}
	step, ok := matchTOTP(secret, normalizeCode(code), u.now())
	if !ok {
		return nil, domain.ErrTwoFactorInvalid
	}
	codes, hashes, err := newRecoveryCodes()
	if err != nil {
		return nil, err
	}
	err = u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		enabled, err := u.factors.Enable(txCtx, actor.ID, factor.Pending, step, hashes, u.now().UTC())
		if err != nil {
			return err
		}
		if !enabled {
			return domain.ErrTwoFactorInvalid
		}
		return u.record(txCtx, actor, user, user, "two_factor.enabled", "")
	})
	if err != nil {
		return nil, err
	}
	return codes, nil
}

// Disable needs both the password and a code, like a sign-in.
func (u *TwoFactorUsecase) Disable(
	ctx context.Context, actor model.AdminActor, password, code string,
) error {
	user, err := u.confirmPassword(ctx, actor.ID, password)
	if err != nil {
		return err
	}
	factor, err := u.factors.Find(ctx, actor.ID)
	if err != nil {
		return err
	}
	if !factor.Enabled() {
		return domain.ErrNotFound
	}
	if err := u.verify(ctx, factor, code); err != nil {
		return err
	}
	return u.remove(ctx, actor, user, user, "two_factor.disabled", "")
}

// Reset turns another admin's two-step sign-in off. Like every change of
// admin access it takes an admin manager, their password and a reason.
func (u *TwoFactorUsecase) Reset(
	ctx context.Context, actor model.AdminActor, targetID model.ID, req model.TwoFactorRequest,
) error {
	reason := strings.TrimSpace(req.Reason)
	if length := utf8.RuneCountInString(reason); length < 10 || length > 500 {
		return domain.ErrInvalidAdminAccess
	}
	if actor.ID == targetID {
		return domain.ErrOwnAdminAccess
	}
	manager, err := u.confirmPassword(ctx, actor.ID, req.CurrentPassword)
	if err != nil {
		return err
	}
	if !hasRole(manager.Role, roleAdminManager) {
		return domain.ErrForbidden
	}
	target, err := u.users.FindByID(ctx, targetID)
	if err != nil {
		return err
	}
	factor, err := u.factors.Find(ctx, targetID)
	if err != nil {
		return err
	}
	if target == nil || !factor.Enabled() {
		return domain.ErrNotFound
	}
	return u.remove(ctx, actor, manager, target, "two_factor.reset", reason)
}

func (u *TwoFactorUsecase) remove(
	ctx context.Context, actor model.AdminActor, actorUser, target *model.User, action, reason string,
) error {
	return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		if err := u.factors.Delete(txCtx, target.ID); err != nil {
			return err
		}
		return u.record(txCtx, actor, actorUser, target, action, reason)
	})
}

func (u *TwoFactorUsecase) record(
	ctx context.Context, actor model.AdminActor, actorUser, target *model.User, action, reason string,
) error {
	metadata := map[string]string{"email": target.Email}
	if reason != "" {
		metadata["reason"] = reason
	}
	return u.audit.RecordAudit(ctx, &model.AdminAuditLog{
		ActorID: actor.ID, ActorEmail: actorUser.Email,
		RequestID: actor.RequestID, TraceID: actor.TraceID,
		Action: action, TargetType: "user", TargetID: target.ID, Metadata: metadata,
	})
}

// verify accepts a current code once, or an unused recovery code.
func (u *TwoFactorUsecase) verify(ctx context.Context, factor *model.TwoFactor, code string) error {
	if err := u.claim(ctx, factor.UserID); err != nil {
		return err
	}
	code = normalizeCode(code)
	accepted := false
	var err error
	if len(code) == 6 {
		secret, openErr := u.open(factor.UserID, factor.Secret)
		if openErr != nil {
			return openErr
		}
		if step, ok := matchTOTP(secret, code, u.now()); ok {
			accepted, err = u.factors.AcceptStep(ctx, factor.UserID, step)
		}
	} else {
		accepted, err = u.factors.UseRecoveryCode(ctx, factor.UserID, hashRecoveryCode(code))
	}
	if err != nil {
		return err
	}
	if !accepted {
		return domain.ErrTwoFactorInvalid
	}
	return nil
}

func (u *TwoFactorUsecase) claim(ctx context.Context, userID model.ID) error {
	claimed, err := u.factors.ClaimAttempt(ctx, userID, twoFactorMaxAttempts, twoFactorAttemptWindow, u.now().UTC())
	if err != nil {
		return err
	}
	if !claimed {
		return domain.ErrTwoFactorAttempts
	}
	return nil
}

func (u *TwoFactorUsecase) confirmPassword(
	ctx context.Context, userID model.ID, password string,
) (*model.User, error) {
	user, err := u.users.FindByID(ctx, userID)
	if err != nil {
		return nil, err
	}
	if user == nil || user.Banned {
		return nil, domain.ErrForbidden
	}
	if bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(password)) != nil {
		return nil, domain.ErrCurrentPasswordIncorrect
	}
	return user, nil
}

// seal encrypts a secret for one user: copied to another account's record it
// does not open.
func (u *TwoFactorUsecase) seal(userID model.ID, secret []byte) (string, error) {
	box, err := u.cipher()
	if err != nil {
		return "", err
	}
	nonce := make([]byte, box.NonceSize())
	if _, err := rand.Read(nonce); err != nil {
		return "", err
	}
	return base64.StdEncoding.EncodeToString(box.Seal(nonce, nonce, secret, []byte(userID.Hex()))), nil
}

func (u *TwoFactorUsecase) open(userID model.ID, sealed string) ([]byte, error) {
	box, err := u.cipher()
	if err != nil {
		return nil, err
	}
	data, err := base64.StdEncoding.DecodeString(sealed)
	if err != nil || len(data) < box.NonceSize() {
		return nil, errors.New("stored authenticator secret is damaged")
	}
	secret, err := box.Open(nil, data[:box.NonceSize()], data[box.NonceSize():], []byte(userID.Hex()))
	if err != nil {
		return nil, errors.New("authenticator secret cannot be decrypted; was JWT_SECRET changed?")
	}
	return secret, nil
}

func (u *TwoFactorUsecase) cipher() (cipher.AEAD, error) {
	block, err := aes.NewCipher(u.key[:])
	if err != nil {
		return nil, err
	}
	return cipher.NewGCM(block)
}

func newRecoveryCodes() (codes, hashes []string, err error) {
	for range twoFactorRecoveryCodes {
		raw := make([]byte, 10)
		if _, err := rand.Read(raw); err != nil {
			return nil, nil, err
		}
		code := strings.ToLower(totpEncoding.EncodeToString(raw))
		codes = append(codes, code[:4]+"-"+code[4:8]+"-"+code[8:12]+"-"+code[12:])
		hashes = append(hashes, hashRecoveryCode(code))
	}
	return codes, hashes, nil
}

func normalizeCode(code string) string {
	return strings.ToLower(strings.NewReplacer(" ", "", "-", "").Replace(strings.TrimSpace(code)))
}

// hashRecoveryCode needs no key: 80 random bits cannot be guessed.
func hashRecoveryCode(code string) string {
	sum := sha256.Sum256([]byte(code))
	return hex.EncodeToString(sum[:])
}
