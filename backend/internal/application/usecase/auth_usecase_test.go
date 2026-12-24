package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

// The whole point of the usecase layer: business rules are tested here with
// fake repositories and a stub token issuer — no gin, no MongoDB, no network.

func newAuthUsecase(users domain.UserRepository, refresh domain.RefreshTokenRepository) *AuthUsecase {
	return NewAuthUsecase(users, refresh, stubIssuer, 15*time.Minute, 24*time.Hour)
}

func TestRegisterRejectsDuplicateEmail(t *testing.T) {
	repo := &fakeUserRepo{existing: &model.User{Email: "taken@example.com"}}
	uc := newAuthUsecase(repo, newFakeRefreshRepo())

	_, err := uc.Register(context.Background(), model.RegisterRequest{Email: "taken@example.com", Password: "abc12345", AcceptPrivacyPolicy: true, PrivacyPolicyVersion: model.PrivacyPolicyVersion})
	if !errors.Is(err, domain.ErrEmailAlreadyExists) {
		t.Fatalf("expected ErrEmailAlreadyExists, got %v", err)
	}
	if repo.created != nil {
		t.Fatal("no user should be created when the email is taken")
	}
}

func TestRegisterHashesPasswordAndDefaultsToCustomer(t *testing.T) {
	repo := &fakeUserRepo{}
	uc := newAuthUsecase(repo, newFakeRefreshRepo())

	user, err := uc.Register(context.Background(), model.RegisterRequest{
		Email: "New@Example.com ", Password: "abc12345", Name: " Ada ", AcceptPrivacyPolicy: true, PrivacyPolicyVersion: model.PrivacyPolicyVersion,
	})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if user.Email != "new@example.com" {
		t.Fatalf("email should be normalized, got %q", user.Email)
	}
	if user.Name != "Ada" {
		t.Fatalf("name should be trimmed, got %q", user.Name)
	}
	if len(user.Role) != 1 || user.Role[0] != "customer" {
		t.Fatalf("expected default customer role, got %v", user.Role)
	}
	if bcrypt.CompareHashAndPassword([]byte(user.Password), []byte("abc12345")) != nil {
		t.Fatal("stored password should be a bcrypt hash of the input")
	}
}

func TestLoginRejectsWrongPassword(t *testing.T) {
	hash, _ := bcrypt.GenerateFromPassword([]byte("correct-password"), bcrypt.DefaultCost)
	repo := &fakeUserRepo{existing: &model.User{ID: model.NewID(), Email: "a@b.com", Password: string(hash)}}
	uc := newAuthUsecase(repo, newFakeRefreshRepo())

	_, _, err := uc.Login(context.Background(), "a@b.com", "wrong-password", "", "Test phone")
	if !errors.Is(err, domain.ErrInvalidCredentials) {
		t.Fatalf("expected ErrInvalidCredentials, got %v", err)
	}
}

func TestLoginRejectsBannedAccount(t *testing.T) {
	hash, _ := bcrypt.GenerateFromPassword([]byte("abc12345"), bcrypt.DefaultCost)
	repo := &fakeUserRepo{existing: &model.User{ID: model.NewID(), Email: "a@b.com", Password: string(hash), Banned: true}}
	uc := newAuthUsecase(repo, newFakeRefreshRepo())

	_, _, err := uc.Login(context.Background(), "a@b.com", "abc12345", "", "Test phone")
	if !errors.Is(err, domain.ErrAccountBanned) {
		t.Fatalf("expected ErrAccountBanned, got %v", err)
	}
}

func TestLoginIssuesAccessAndRefreshTokens(t *testing.T) {
	hash, _ := bcrypt.GenerateFromPassword([]byte("abc12345"), bcrypt.DefaultCost)
	repo := &fakeUserRepo{existing: &model.User{ID: model.NewID(), Email: "a@b.com", Password: string(hash), Role: []string{"customer"}}}
	uc := newAuthUsecase(repo, newFakeRefreshRepo())

	tokens, user, err := uc.Login(context.Background(), "a@b.com", "abc12345", "", "Test phone")
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if tokens.Access != "signed-token" {
		t.Fatalf("expected issued access token, got %q", tokens.Access)
	}
	if tokens.Refresh == "" {
		t.Fatal("expected a refresh token to be issued")
	}
	if user == nil || user.Email != "a@b.com" {
		t.Fatalf("expected the authenticated user, got %v", user)
	}
}

func TestRefreshRotatesTokenAndDetectsReuse(t *testing.T) {
	hash, _ := bcrypt.GenerateFromPassword([]byte("abc12345"), bcrypt.DefaultCost)
	repo := &fakeUserRepo{existing: &model.User{ID: model.NewID(), Email: "a@b.com", Password: string(hash), Role: []string{"customer"}}}
	refresh := newFakeRefreshRepo()
	uc := newAuthUsecase(repo, refresh)

	tokens, _, err := uc.Login(context.Background(), "a@b.com", "abc12345", "", "Test phone")
	if err != nil {
		t.Fatalf("login failed: %v", err)
	}

	rotated, _, err := uc.Refresh(context.Background(), tokens.Refresh, "")
	if err != nil {
		t.Fatalf("refresh failed: %v", err)
	}
	if rotated.Refresh == tokens.Refresh {
		t.Fatal("refresh must rotate the refresh token")
	}

	// Reusing the now-revoked original token is treated as theft.
	_, _, err = uc.Refresh(context.Background(), tokens.Refresh, "")
	if !errors.Is(err, domain.ErrInvalidRefreshToken) {
		t.Fatalf("expected ErrInvalidRefreshToken on reuse, got %v", err)
	}
	if !refresh.revokeAllCalled {
		t.Fatal("reuse of a revoked token must revoke the whole family")
	}
}

func TestRefreshRejectsExpiredToken(t *testing.T) {
	hash, _ := bcrypt.GenerateFromPassword([]byte("abc12345"), bcrypt.DefaultCost)
	repo := &fakeUserRepo{existing: &model.User{ID: model.NewID(), Email: "a@b.com", Password: string(hash), Role: []string{"customer"}}}
	// Negative refresh TTL makes the issued token already expired.
	uc := NewAuthUsecase(repo, newFakeRefreshRepo(), stubIssuer, 15*time.Minute, -time.Hour)

	tokens, _, _ := uc.Login(context.Background(), "a@b.com", "abc12345", "", "Test phone")
	_, _, err := uc.Refresh(context.Background(), tokens.Refresh, "")
	if !errors.Is(err, domain.ErrInvalidRefreshToken) {
		t.Fatalf("expected ErrInvalidRefreshToken for expired token, got %v", err)
	}
}

func TestLogoutRevokesRefreshToken(t *testing.T) {
	hash, _ := bcrypt.GenerateFromPassword([]byte("abc12345"), bcrypt.DefaultCost)
	repo := &fakeUserRepo{existing: &model.User{ID: model.NewID(), Email: "a@b.com", Password: string(hash), Role: []string{"customer"}}}
	uc := newAuthUsecase(repo, newFakeRefreshRepo())

	tokens, _, _ := uc.Login(context.Background(), "a@b.com", "abc12345", "", "Test phone")
	if err := uc.Logout(context.Background(), tokens.Refresh); err != nil {
		t.Fatalf("logout failed: %v", err)
	}
	if _, _, err := uc.Refresh(context.Background(), tokens.Refresh, ""); !errors.Is(err, domain.ErrInvalidRefreshToken) {
		t.Fatalf("a logged-out token must not refresh, got %v", err)
	}
}

func TestRegisterRejectsWeakPassword(t *testing.T) {
	repo := &fakeUserRepo{}
	uc := newAuthUsecase(repo, newFakeRefreshRepo())

	_, err := uc.Register(context.Background(), model.RegisterRequest{Email: "a@b.com", Password: "onlyletters", AcceptPrivacyPolicy: true, PrivacyPolicyVersion: model.PrivacyPolicyVersion})
	if !errors.Is(err, domain.ErrWeakPassword) {
		t.Fatalf("expected ErrWeakPassword, got %v", err)
	}
	if repo.created != nil {
		t.Fatal("no user should be created with a weak password")
	}
}

func newPasswordUser(t *testing.T, password string) *model.User {
	t.Helper()
	hash, err := bcrypt.GenerateFromPassword([]byte(password), bcrypt.MinCost)
	if err != nil {
		t.Fatal(err)
	}
	return &model.User{ID: model.NewID(), Email: "a@b.com", Password: string(hash), Role: []string{"customer"}}
}

func TestChangePasswordStoresHashRevokesSessionsAndIssuesTokens(t *testing.T) {
	user := newPasswordUser(t, "abc12345")
	repo := &fakeUserRepo{existing: user}
	refresh := newFakeRefreshRepo()
	uc := newAuthUsecase(repo, refresh)
	otherDevice, _, err := uc.Login(context.Background(), "a@b.com", "abc12345", "", "Test phone")
	if err != nil {
		t.Fatal(err)
	}

	before := time.Now().UTC()
	tokens, updated, err := uc.ChangePassword(context.Background(), user.ID, model.ChangePasswordRequest{
		CurrentPassword: "abc12345",
		NewPassword:     "N3w-Password",
	})
	if err != nil {
		t.Fatalf("unexpected error: %v", err)
	}
	if tokens.Access == "" || tokens.Refresh == "" {
		t.Fatal("the calling device should receive a fresh token pair")
	}
	if bcrypt.CompareHashAndPassword([]byte(repo.passwordHash), []byte("N3w-Password")) != nil {
		t.Fatal("stored password should be a bcrypt hash of the new password")
	}
	if repo.passwordChangedAt.Before(before) {
		t.Fatalf("password change time %v should not predate the call %v", repo.passwordChangedAt, before)
	}
	if updated.PasswordChangedAt == nil || !updated.PasswordChangedAt.Equal(repo.passwordChangedAt) {
		t.Fatal("returned user should carry the stored change time")
	}
	if !refresh.deleteAllCalled {
		t.Fatal("changing the password must end existing refresh sessions")
	}
	// The other device refreshing first is the realistic order: its access
	// token is rejected, so it tries its old refresh token straight away.
	if _, _, err := uc.Refresh(context.Background(), otherDevice.Refresh, ""); !errors.Is(err, domain.ErrInvalidRefreshToken) {
		t.Fatalf("another device's refresh token must stop working, got %v", err)
	}
	if refresh.revokeAllCalled {
		t.Fatal("an ended session must not trigger reuse detection")
	}
	if _, _, err := uc.Refresh(context.Background(), tokens.Refresh, ""); err != nil {
		t.Fatalf("the device that changed the password must stay signed in, got %v", err)
	}
}

func TestChangePasswordRejectsInvalidRequests(t *testing.T) {
	tests := []struct {
		name    string
		banned  bool
		req     model.ChangePasswordRequest
		wantErr error
	}{
		{
			name:    "wrong current password",
			req:     model.ChangePasswordRequest{CurrentPassword: "wrong1234", NewPassword: "N3w-Password"},
			wantErr: domain.ErrCurrentPasswordIncorrect,
		},
		{
			name:    "same password",
			req:     model.ChangePasswordRequest{CurrentPassword: "abc12345", NewPassword: "abc12345"},
			wantErr: domain.ErrPasswordUnchanged,
		},
		{
			name:    "weak new password",
			req:     model.ChangePasswordRequest{CurrentPassword: "abc12345", NewPassword: "short1"},
			wantErr: domain.ErrWeakPassword,
		},
		{
			name:    "banned account",
			banned:  true,
			req:     model.ChangePasswordRequest{CurrentPassword: "abc12345", NewPassword: "N3w-Password"},
			wantErr: domain.ErrAccountBanned,
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			user := newPasswordUser(t, "abc12345")
			user.Banned = tt.banned
			repo := &fakeUserRepo{existing: user}
			refresh := newFakeRefreshRepo()
			uc := newAuthUsecase(repo, refresh)

			_, _, err := uc.ChangePassword(context.Background(), user.ID, tt.req)
			if !errors.Is(err, tt.wantErr) {
				t.Fatalf("expected %v, got %v", tt.wantErr, err)
			}
			if repo.passwordHash != "" || refresh.deleteAllCalled {
				t.Fatal("a rejected change must not update the password or revoke sessions")
			}
		})
	}
}

func TestChangePasswordUnknownUser(t *testing.T) {
	uc := newAuthUsecase(&fakeUserRepo{}, newFakeRefreshRepo())
	_, _, err := uc.ChangePassword(context.Background(), model.NewID(), model.ChangePasswordRequest{
		CurrentPassword: "abc12345", NewPassword: "N3w-Password",
	})
	if !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("expected ErrNotFound, got %v", err)
	}
}

func stubIssuer(userID, email string, role []string, sessionID string, ttl time.Duration) (string, error) {
	return "signed-token", nil
}

// fakeUserRepo is an in-memory domain.UserRepository for usecase tests.
type fakeUserRepo struct {
	existing          *model.User
	created           *model.User
	passwordHash      string
	passwordChangedAt time.Time
}

func (*fakeUserRepo) MarkEmailVerified(context.Context, model.ID, time.Time) error { return nil }

func (f *fakeUserRepo) UpdatePassword(_ context.Context, _ model.ID, hash string, changedAt time.Time) error {
	f.passwordHash = hash
	f.passwordChangedAt = changedAt
	return nil
}

func (f *fakeUserRepo) Create(_ context.Context, user *model.User) error {
	f.created = user
	return nil
}

func (f *fakeUserRepo) FindByEmail(_ context.Context, _ string) (*model.User, error) {
	return f.existing, nil
}

func (f *fakeUserRepo) FindByID(_ context.Context, _ model.ID) (*model.User, error) {
	return f.existing, nil
}

func (f *fakeUserRepo) FindAll(_ context.Context) ([]model.User, error) { return nil, nil }

func (f *fakeUserRepo) SetBanned(_ context.Context, _ model.ID, _ bool) error { return nil }

func (f *fakeUserRepo) UpdateProfile(_ context.Context, _ model.ID, _ model.UpdateProfileRequest) error {
	return nil
}

func (f *fakeUserRepo) ApplySeller(_ context.Context, _ model.ID, _ model.SellerApplyRequest) error {
	return nil
}

func (f *fakeUserRepo) ApproveSeller(_ context.Context, _ model.ID) error { return nil }

// fakeRefreshRepo is an in-memory domain.RefreshTokenRepository keyed by hash.
type fakeRefreshRepo struct {
	tokens          map[string]*model.RefreshToken
	revokeAllCalled bool
	deleteAllCalled bool
}

func (f *fakeRefreshRepo) DeleteAllForUser(_ context.Context, userID model.ID) error {
	f.deleteAllCalled = true
	for hash, t := range f.tokens {
		if t.UserID == userID {
			delete(f.tokens, hash)
		}
	}
	return nil
}

func newFakeRefreshRepo() *fakeRefreshRepo {
	return &fakeRefreshRepo{tokens: map[string]*model.RefreshToken{}}
}

func (f *fakeRefreshRepo) Create(_ context.Context, token *model.RefreshToken) error {
	if token.ID.IsZero() {
		token.ID = model.NewID()
	}
	f.tokens[token.TokenHash] = token
	return nil
}

func (f *fakeRefreshRepo) FindByHash(_ context.Context, hash string) (*model.RefreshToken, error) {
	return f.tokens[hash], nil
}

func (f *fakeRefreshRepo) Revoke(_ context.Context, id model.ID) error {
	for _, t := range f.tokens {
		if t.ID == id {
			t.Revoked = true
		}
	}
	return nil
}

func (f *fakeRefreshRepo) RevokeAllForUser(_ context.Context, userID model.ID) error {
	f.revokeAllCalled = true
	for _, t := range f.tokens {
		if t.UserID == userID {
			t.Revoked = true
		}
	}
	return nil
}

func (*fakeUserRepo) Page(context.Context, model.PageRequest, model.UserListFilter) ([]model.User, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func TestRenewedTokensStayInTheirSession(t *testing.T) {
	hash, _ := bcrypt.GenerateFromPassword([]byte("abc12345"), bcrypt.MinCost)
	user := &model.User{ID: model.NewID(), Email: "a@b.com", Password: string(hash)}
	refresh := newFakeRefreshRepo()
	uc := newAuthUsecase(&fakeUserRepo{existing: user}, refresh)
	first, _, err := uc.Login(t.Context(), "a@b.com", "abc12345", "", "Pixel 10")
	if err != nil {
		t.Fatal(err)
	}
	stored := *refresh.tokens[hashToken(first.Refresh)]
	if stored.SessionID.IsZero() || stored.Device != "Pixel 10" || stored.SignedInAt.IsZero() {
		t.Fatalf("sign-in = %+v", stored)
	}
	second, _, err := uc.Refresh(t.Context(), first.Refresh, "Another name")
	if err != nil {
		t.Fatal(err)
	}
	renewed := refresh.tokens[hashToken(second.Refresh)]
	if renewed.SessionID != stored.SessionID || renewed.Device != "Pixel 10" || !renewed.SignedInAt.Equal(stored.SignedInAt) {
		t.Fatalf("renewed = %+v, want the session of %+v", renewed, stored)
	}

	// A renewal that ran while the device was signed out leaves a token that
	// must not bring the session back, nor end the user's other sessions.
	user.EndedSessions = []model.EndedSession{{ID: stored.SessionID, At: time.Now()}}
	for range 2 {
		if _, _, err := uc.Refresh(t.Context(), second.Refresh, ""); !errors.Is(err, domain.ErrInvalidRefreshToken) {
			t.Fatalf("a signed-out session renewed: %v", err)
		}
	}
	if refresh.revokeAllCalled {
		t.Fatal("signing out one device ended them all")
	}
}

func TestTokenFromBeforeSessionsStartsOne(t *testing.T) {
	user := &model.User{ID: model.NewID(), Email: "a@b.com"}
	signedIn := time.Now().Add(-time.Hour)
	old := &model.RefreshToken{
		ID: model.NewID(), UserID: user.ID, TokenHash: hashToken("old"), ExpiresAt: time.Now().Add(time.Hour), CreatedAt: signedIn,
	}
	refresh := newFakeRefreshRepo()
	refresh.tokens[old.TokenHash] = old
	tokens, _, err := newAuthUsecase(&fakeUserRepo{existing: user}, refresh).Refresh(t.Context(), "old", "Chrome, Windows")
	if err != nil {
		t.Fatal(err)
	}
	renewed := refresh.tokens[hashToken(tokens.Refresh)]
	if renewed.SessionID != old.ID || renewed.Device != "Chrome, Windows" || !renewed.SignedInAt.Equal(signedIn) {
		t.Fatalf("renewed = %+v", renewed)
	}
}
