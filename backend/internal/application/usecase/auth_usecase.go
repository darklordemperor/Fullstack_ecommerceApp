// Package usecase holds application business logic. Each usecase depends only
// on domain ports (interfaces) and is free of gin, HTTP, and direct MongoDB
// access, so the rules can be unit-tested with fakes and reused across
// transports (HTTP today, gRPC/CLI tomorrow).
package usecase

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"log/slog"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

// TokenIssuer signs a short-lived access token for a user. Injecting it (rather
// than calling the JWT/middleware package directly) keeps this layer free of
// infrastructure imports and lets tests pass a stub.
//
// sessionID names the sign-in, so that it can be signed out from elsewhere.
type TokenIssuer func(userID, email string, role []string, sessionID string, ttl time.Duration) (string, error)

// Tokens is an access token paired with the refresh token that renews it.
type Tokens struct {
	Access  string
	Refresh string
}

// AuthUsecase implements registration, login, and token refresh business rules.
type AuthUsecase struct {
	users      domain.UserRepository
	refresh    domain.RefreshTokenRepository
	issue      TokenIssuer
	accessTTL  time.Duration
	refreshTTL time.Duration
	secondStep func(ctx context.Context, userID model.ID, code string) error
	signedIn   func(ctx context.Context, userID model.ID, session model.Session) error
}

// WithSignInNotice hears of every sign-in with a password. Its failure never
// keeps the user out.
func (u *AuthUsecase) WithSignInNotice(
	notice func(ctx context.Context, userID model.ID, session model.Session) error,
) *AuthUsecase {
	u.signedIn = notice
	return u
}

// WithSecondStep adds a check between the right password and the tokens.
func (u *AuthUsecase) WithSecondStep(
	check func(ctx context.Context, userID model.ID, code string) error,
) *AuthUsecase {
	u.secondStep = check
	return u
}

func NewAuthUsecase(
	users domain.UserRepository,
	refresh domain.RefreshTokenRepository,
	issue TokenIssuer,
	accessTTL, refreshTTL time.Duration,
) *AuthUsecase {
	return &AuthUsecase{
		users:      users,
		refresh:    refresh,
		issue:      issue,
		accessTTL:  accessTTL,
		refreshTTL: refreshTTL,
	}
}

// Register creates a customer account. Request-shape validation is a delivery
// concern handled at the HTTP layer; this method enforces the business rule
// that emails are unique and persists a bcrypt-hashed password.
func (u *AuthUsecase) Register(ctx context.Context, req model.RegisterRequest) (*model.User, error) {
	if !req.AcceptPrivacyPolicy || req.PrivacyPolicyVersion != model.PrivacyPolicyVersion {
		return nil, domain.ErrPrivacyPolicyNotAccepted
	}
	if image := strings.TrimSpace(req.ProfileImage); image != "" {
		// A new account has no stored photo to keep, so inline data is refused;
		// clients upload the photo after signing in.
		if err := checkImageReference(image, nil); err != nil {
			return nil, err
		}
	}
	if err := ValidatePassword(req.Password); err != nil {
		return nil, err
	}
	existing, err := u.users.FindByEmail(ctx, req.Email)
	if err != nil {
		return nil, err
	}
	if existing != nil {
		return nil, domain.ErrEmailAlreadyExists
	}

	hash, err := bcrypt.GenerateFromPassword([]byte(req.Password), bcrypt.DefaultCost)
	if err != nil {
		return nil, err
	}

	user := &model.User{
		Name:         strings.TrimSpace(req.Name),
		Lastname:     strings.TrimSpace(req.Lastname),
		Age:          req.Age,
		Gender:       strings.TrimSpace(req.Gender),
		Address:      strings.TrimSpace(req.Address),
		ProfileImage: strings.TrimSpace(req.ProfileImage),
		Email:        strings.ToLower(strings.TrimSpace(req.Email)),
		Password:     string(hash),
		Role:         []string{"customer"},
	}
	now := time.Now().UTC()
	user.Consents = model.RegistrationConsents(req.MarketingOptIn, now)
	// The registration address seeds the address book. It is free text, so
	// the entry needs review until the customer adds a phone and location.
	if user.Address != "" {
		user.Addresses = []model.Address{legacyAddress(user, user.Address, now)}
	}
	if err := u.users.Create(ctx, user); err != nil {
		return nil, err
	}
	return user, nil
}

// Login verifies credentials and returns a fresh access + refresh token pair.
// It returns domain.ErrInvalidCredentials for both an unknown email and a wrong
// password, so the response never reveals which accounts exist. device is how
// the sign-in is listed to the user.
func (u *AuthUsecase) Login(ctx context.Context, email, password, code, device string) (Tokens, *model.User, error) {
	user, err := u.users.FindByEmail(ctx, email)
	if err != nil {
		return Tokens{}, nil, err
	}
	if user == nil || bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(password)) != nil {
		return Tokens{}, nil, domain.ErrInvalidCredentials
	}
	if user.Banned {
		return Tokens{}, nil, domain.ErrAccountBanned
	}
	if u.secondStep != nil {
		if err := u.secondStep(ctx, user.ID, code); err != nil {
			return Tokens{}, nil, err
		}
	}
	session := model.Session{ID: model.NewID(), Device: device, SignedInAt: time.Now()}
	tokens, user, err := u.issueTokens(ctx, user, session)
	if err == nil && u.signedIn != nil {
		if noticeErr := u.signedIn(ctx, user.ID, session); noticeErr != nil {
			slog.ErrorContext(ctx, "sign-in notice failed", "user_id", user.ID.Hex(), "error", noticeErr)
		}
	}
	return tokens, user, err
}

// Refresh exchanges a valid refresh token for a new access + refresh pair,
// rotating the refresh token (the presented one is revoked). Presenting an
// already-revoked token means it was rotated already — a sign of theft — so the
// whole family is revoked and the request rejected.
func (u *AuthUsecase) Refresh(ctx context.Context, refreshToken, device string) (Tokens, *model.User, error) {
	stored, err := u.refresh.FindByHash(ctx, hashToken(refreshToken))
	if err != nil {
		return Tokens{}, nil, err
	}
	if stored == nil {
		return Tokens{}, nil, domain.ErrInvalidRefreshToken
	}
	if stored.Revoked {
		_ = u.refresh.RevokeAllForUser(ctx, stored.UserID)
		return Tokens{}, nil, domain.ErrInvalidRefreshToken
	}
	if time.Now().After(stored.ExpiresAt) {
		return Tokens{}, nil, domain.ErrInvalidRefreshToken
	}

	user, err := u.users.FindByID(ctx, stored.UserID)
	if err != nil {
		return Tokens{}, nil, err
	}
	if user == nil || user.Banned {
		_ = u.refresh.Revoke(ctx, stored.ID)
		return Tokens{}, nil, domain.ErrInvalidRefreshToken
	}

	session := stored.Session()
	// Signed out while an earlier renewal was running, which stored this token.
	// It is left as it is: revoked, the device's next try would count as theft.
	if user.SessionEnded(session.ID) {
		return Tokens{}, nil, domain.ErrInvalidRefreshToken
	}
	if session.Device == "" {
		session.Device = device
	}
	if err := u.refresh.Revoke(ctx, stored.ID); err != nil {
		return Tokens{}, nil, err
	}
	return u.issueTokens(ctx, user, session)
}

// Logout revokes the given refresh token so it can no longer be exchanged.
// Unknown tokens are treated as already logged out (no error).
func (u *AuthUsecase) Logout(ctx context.Context, refreshToken string) error {
	stored, err := u.refresh.FindByHash(ctx, hashToken(refreshToken))
	if err != nil {
		return err
	}
	if stored == nil {
		return nil
	}
	return u.refresh.Revoke(ctx, stored.ID)
}

// ChangePassword replaces the signed-in user's password after verifying the
// current one. Every existing refresh token is deleted before the new hash is
// stored, so a failure part-way leaves other sessions signed out rather than
// still valid. Deletion (not revocation) matters: other devices will present
// their old refresh token, and a revoked one would trigger reuse detection
// and sign out the new session too. The returned token pair keeps only the
// calling device signed in; access tokens issued before the change are
// rejected by the auth middleware through User.PasswordChangedAt.
func (u *AuthUsecase) ChangePassword(
	ctx context.Context,
	userID model.ID,
	req model.ChangePasswordRequest,
) (Tokens, *model.User, error) {
	user, err := u.users.FindByID(ctx, userID)
	if err != nil {
		return Tokens{}, nil, err
	}
	if user == nil {
		return Tokens{}, nil, domain.ErrNotFound
	}
	if user.Banned {
		return Tokens{}, nil, domain.ErrAccountBanned
	}
	if bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(req.CurrentPassword)) != nil {
		return Tokens{}, nil, domain.ErrCurrentPasswordIncorrect
	}
	if req.NewPassword == req.CurrentPassword {
		return Tokens{}, nil, domain.ErrPasswordUnchanged
	}
	if err := ValidatePassword(req.NewPassword); err != nil {
		return Tokens{}, nil, err
	}
	hash, err := bcrypt.GenerateFromPassword([]byte(req.NewPassword), bcrypt.DefaultCost)
	if err != nil {
		return Tokens{}, nil, err
	}

	if err := u.refresh.DeleteAllForUser(ctx, user.ID); err != nil {
		return Tokens{}, nil, err
	}
	changedAt := time.Now().UTC()
	if err := u.users.UpdatePassword(ctx, user.ID, string(hash), changedAt); err != nil {
		return Tokens{}, nil, err
	}
	user.Password = string(hash)
	user.PasswordChangedAt = &changedAt
	return u.issueTokens(ctx, user, model.Session{Device: req.Device})
}

// issueTokens mints an access token and persists a new (hashed) refresh token
// for the session, a new one when it has no id.
func (u *AuthUsecase) issueTokens(
	ctx context.Context, user *model.User, session model.Session,
) (Tokens, *model.User, error) {
	now := time.Now()
	if session.ID.IsZero() {
		session.ID, session.SignedInAt = model.NewID(), now
	}
	access, err := u.issue(user.ID.Hex(), user.Email, user.Role, session.ID.Hex(), u.accessTTL)
	if err != nil {
		return Tokens{}, nil, err
	}
	raw, err := newOpaqueToken()
	if err != nil {
		return Tokens{}, nil, err
	}
	record := &model.RefreshToken{
		UserID:     user.ID,
		TokenHash:  hashToken(raw),
		ExpiresAt:  now.Add(u.refreshTTL),
		SessionID:  session.ID,
		Device:     session.Device,
		SignedInAt: session.SignedInAt,
	}
	if err := u.refresh.Create(ctx, record); err != nil {
		return Tokens{}, nil, err
	}
	return Tokens{Access: access, Refresh: raw}, user, nil
}

// newOpaqueToken returns a cryptographically random 256-bit token as hex.
func newOpaqueToken() (string, error) {
	b := make([]byte, 32)
	if _, err := rand.Read(b); err != nil {
		return "", err
	}
	return hex.EncodeToString(b), nil
}

// hashToken returns the SHA-256 hex of a token; only the hash is ever stored.
func hashToken(token string) string {
	sum := sha256.Sum256([]byte(token))
	return hex.EncodeToString(sum[:])
}
