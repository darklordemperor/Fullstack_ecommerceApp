package usecase

import (
	"context"
	"errors"
	"strings"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

type accountFixture struct {
	uc      *AccountUsecase
	users   *accountUsers
	codes   *accountCodes
	refresh *fakeRefreshRepo
	mail    *recordingMail
	clock   time.Time
	nextKey string
}

func newAccountFixture(t *testing.T, user *model.User) *accountFixture {
	t.Helper()
	f := &accountFixture{
		users:   &accountUsers{user: user},
		codes:   &accountCodes{items: map[string]*model.AccountCode{}},
		refresh: newFakeRefreshRepo(),
		mail:    &recordingMail{},
		clock:   time.Date(2026, 11, 30, 9, 0, 0, 0, time.UTC),
		nextKey: "123456",
	}
	f.uc = NewAccountUsecase(f.users, f.codes, f.refresh, f.mail, "test-secret")
	f.uc.now = func() time.Time { return f.clock }
	f.uc.newCode = func() (string, error) { return f.nextKey, nil }
	return f
}

func accountUser(t *testing.T) *model.User {
	t.Helper()
	hash, err := bcrypt.GenerateFromPassword([]byte("abc12345"), bcrypt.MinCost)
	if err != nil {
		t.Fatal(err)
	}
	return &model.User{ID: model.NewID(), Email: "ada@example.com", Password: string(hash), Role: []string{"customer"}}
}

func TestPasswordResetSendsCodeAndResetsPassword(t *testing.T) {
	f := newAccountFixture(t, accountUser(t))
	ctx := context.Background()
	if err := f.refresh.Create(ctx, &model.RefreshToken{UserID: f.users.user.ID, TokenHash: "old"}); err != nil {
		t.Fatal(err)
	}

	if err := f.uc.RequestPasswordReset(ctx, " ada@example.com "); err != nil {
		t.Fatal(err)
	}
	if len(f.mail.sent) != 1 || f.mail.sent[0].To != "ada@example.com" ||
		!strings.Contains(f.mail.sent[0].Text, "123456") {
		t.Fatalf("expected one reset email with the code, got %+v", f.mail.sent)
	}
	stored := f.codes.only(t)
	if strings.Contains(stored.CodeHash, "123456") || len(stored.CodeHash) != 64 {
		t.Fatalf("only an HMAC of the code may be stored, got %q", stored.CodeHash)
	}

	err := f.uc.ResetPassword(ctx, model.ResetPasswordRequest{
		Email: "ada@example.com", Code: "123456", NewPassword: "N3w-Password",
	})
	if err != nil {
		t.Fatalf("reset: %v", err)
	}
	if bcrypt.CompareHashAndPassword([]byte(f.users.passwordHash), []byte("N3w-Password")) != nil {
		t.Fatal("new password should be stored")
	}
	if !f.refresh.deleteAllCalled || len(f.refresh.tokens) != 0 {
		t.Fatal("a reset must end every session")
	}
	if !f.users.user.EmailVerified {
		t.Fatal("receiving the reset code proves control of the email")
	}
	if len(f.codes.items) != 0 {
		t.Fatal("a used code must be consumed")
	}
	err = f.uc.ResetPassword(ctx, model.ResetPasswordRequest{
		Email: "ada@example.com", Code: "123456", NewPassword: "An0ther-Pass",
	})
	if !errors.Is(err, domain.ErrInvalidAccountCode) {
		t.Fatalf("a code must work only once, got %v", err)
	}
}

func TestPasswordResetDoesNotRevealAccounts(t *testing.T) {
	banned := accountUser(t)
	banned.Banned = true
	for name, user := range map[string]*model.User{"unknown": nil, "banned": banned} {
		t.Run(name, func(t *testing.T) {
			f := newAccountFixture(t, user)
			if err := f.uc.RequestPasswordReset(context.Background(), "ada@example.com"); err != nil {
				t.Fatalf("must report success, got %v", err)
			}
			if len(f.mail.sent) != 0 {
				t.Fatal("no email may be sent")
			}
			err := f.uc.ResetPassword(context.Background(), model.ResetPasswordRequest{
				Email: "ada@example.com", Code: "123456", NewPassword: "N3w-Password",
			})
			if !errors.Is(err, domain.ErrInvalidAccountCode) {
				t.Fatalf("expected the same invalid-code error, got %v", err)
			}
		})
	}

	f := newAccountFixture(t, accountUser(t))
	f.mail.fail = errors.New("smtp down")
	if err := f.uc.RequestPasswordReset(context.Background(), "ada@example.com"); err != nil {
		t.Fatalf("delivery failure must not reveal the account, got %v", err)
	}
}

func TestAccountCodeLimitsGuessesExpiryAndResends(t *testing.T) {
	f := newAccountFixture(t, accountUser(t))
	ctx := context.Background()
	reset := func(code string) error {
		return f.uc.ResetPassword(ctx, model.ResetPasswordRequest{
			Email: "ada@example.com", Code: code, NewPassword: "N3w-Password",
		})
	}
	if err := f.uc.RequestPasswordReset(ctx, "ada@example.com"); err != nil {
		t.Fatal(err)
	}

	// A second request within the cooldown sends nothing and keeps the code.
	f.clock = f.clock.Add(30 * time.Second)
	f.nextKey = "654321"
	if err := f.uc.RequestPasswordReset(ctx, "ada@example.com"); err != nil || len(f.mail.sent) != 1 {
		t.Fatalf("cooldown should suppress a resend: err=%v sent=%d", err, len(f.mail.sent))
	}

	for i := 0; i < accountCodeMaxAttempts; i++ {
		if err := reset("000000"); !errors.Is(err, domain.ErrInvalidAccountCode) {
			t.Fatalf("wrong guess %d: %v", i, err)
		}
	}
	if err := reset("123456"); !errors.Is(err, domain.ErrInvalidAccountCode) {
		t.Fatalf("the right code must fail once the attempts are used up, got %v", err)
	}

	// After the cooldown a new code replaces the locked one, with fresh attempts.
	f.clock = f.clock.Add(time.Minute)
	if err := f.uc.RequestPasswordReset(ctx, "ada@example.com"); err != nil || len(f.mail.sent) != 2 {
		t.Fatalf("resend after cooldown: err=%v sent=%d", err, len(f.mail.sent))
	}
	f.clock = f.clock.Add(accountCodeTTL + time.Second)
	if err := reset("654321"); !errors.Is(err, domain.ErrInvalidAccountCode) {
		t.Fatalf("an expired code must fail, got %v", err)
	}
	if err := reset("12345"); !errors.Is(err, domain.ErrInvalidAccountCode) {
		t.Fatalf("a malformed code must fail, got %v", err)
	}
	if err := reset("654321"); !errors.Is(err, domain.ErrInvalidAccountCode) || f.users.passwordHash != "" {
		t.Fatal("no failed reset may change the password")
	}
}

func TestPasswordResetEnforcesPasswordPolicy(t *testing.T) {
	f := newAccountFixture(t, accountUser(t))
	err := f.uc.ResetPassword(context.Background(), model.ResetPasswordRequest{
		Email: "ada@example.com", Code: "123456", NewPassword: "short",
	})
	if !errors.Is(err, domain.ErrWeakPassword) {
		t.Fatalf("expected ErrWeakPassword, got %v", err)
	}
}

func TestEmailVerification(t *testing.T) {
	f := newAccountFixture(t, accountUser(t))
	ctx := context.Background()
	id := f.users.user.ID

	if err := f.uc.RequestEmailVerification(ctx, id); err != nil {
		t.Fatal(err)
	}
	if len(f.mail.sent) != 1 || !strings.Contains(f.mail.sent[0].Subject, "Verify") {
		t.Fatalf("expected a verification email, got %+v", f.mail.sent)
	}
	if err := f.uc.RequestEmailVerification(ctx, id); !errors.Is(err, domain.ErrAccountCodeRecentlySent) {
		t.Fatalf("signed-in resend within the cooldown should say so, got %v", err)
	}
	if _, err := f.uc.VerifyEmail(ctx, id, "999999"); !errors.Is(err, domain.ErrInvalidAccountCode) {
		t.Fatalf("expected ErrInvalidAccountCode, got %v", err)
	}
	// A password-reset code is not a verification code.
	f.clock = f.clock.Add(2 * time.Minute)
	f.nextKey = "777777"
	if err := f.uc.RequestPasswordReset(ctx, "ada@example.com"); err != nil {
		t.Fatal(err)
	}
	if _, err := f.uc.VerifyEmail(ctx, id, "777777"); !errors.Is(err, domain.ErrInvalidAccountCode) {
		t.Fatalf("codes are bound to their purpose, got %v", err)
	}

	user, err := f.uc.VerifyEmail(ctx, id, "123456")
	if err != nil || !user.EmailVerified {
		t.Fatalf("verify: %+v %v", user, err)
	}
	sent := len(f.mail.sent)
	if err := f.uc.RequestEmailVerification(ctx, id); err != nil || len(f.mail.sent) != sent {
		t.Fatal("verified accounts get no further verification email")
	}
}

func TestSellerApplicationRequiresVerifiedEmail(t *testing.T) {
	user := accountUser(t)
	users := &accountUsers{user: user}
	uc := NewUserUsecase(users)
	req := model.SellerApplyRequest{ShopName: "Shop", ShopLocation: "Bangkok", TaxPayerNumber: "123"}

	if err := uc.ApplySeller(context.Background(), user.ID, req); !errors.Is(err, domain.ErrEmailNotVerified) {
		t.Fatalf("expected ErrEmailNotVerified, got %v", err)
	}
	if users.appliedSeller {
		t.Fatal("an unverified account must not be recorded as a seller applicant")
	}
	user.EmailVerified = true
	if err := uc.ApplySeller(context.Background(), user.ID, req); err != nil || !users.appliedSeller {
		t.Fatalf("verified accounts may apply, err=%v", err)
	}
}

func TestRandomCodeIsSixDigits(t *testing.T) {
	for i := 0; i < 50; i++ {
		code, err := randomCode()
		if err != nil || len(code) != accountCodeDigits || strings.Trim(code, "0123456789") != "" {
			t.Fatalf("unexpected code %q (%v)", code, err)
		}
	}
}

// accountUsers is a single-user store keyed by email.
type accountUsers struct {
	addressStore
	user          *model.User
	passwordHash  string
	appliedSeller bool
}

func (s *accountUsers) FindByEmail(_ context.Context, email string) (*model.User, error) {
	if s.user == nil || !strings.EqualFold(s.user.Email, strings.TrimSpace(email)) {
		return nil, nil
	}
	copied := *s.user
	return &copied, nil
}

func (s *accountUsers) FindByID(context.Context, model.ID) (*model.User, error) {
	if s.user == nil {
		return nil, nil
	}
	copied := *s.user
	return &copied, nil
}

func (s *accountUsers) UpdatePassword(_ context.Context, _ model.ID, hash string, _ time.Time) error {
	s.passwordHash = hash
	return nil
}

func (s *accountUsers) MarkEmailVerified(_ context.Context, _ model.ID, at time.Time) error {
	s.user.EmailVerified = true
	s.user.EmailVerifiedAt = &at
	return nil
}

func (s *accountUsers) ApplySeller(context.Context, model.ID, model.SellerApplyRequest) error {
	s.appliedSeller = true
	return nil
}

// accountCodes mirrors the MongoDB repository: one code per user and purpose,
// attempts claimed only while unexpired and under the limit.
type accountCodes struct {
	items map[string]*model.AccountCode
}

func (r *accountCodes) key(userID model.ID, purpose string) string {
	return userID.Hex() + "|" + purpose
}

func (r *accountCodes) Replace(_ context.Context, code *model.AccountCode) error {
	stored := *code
	if existing := r.items[r.key(code.UserID, code.Purpose)]; existing != nil {
		stored.ID = existing.ID
	} else {
		stored.ID = model.NewID()
	}
	stored.Attempts = 0
	r.items[r.key(code.UserID, code.Purpose)] = &stored
	code.ID = stored.ID
	return nil
}

func (r *accountCodes) Find(_ context.Context, userID model.ID, purpose string) (*model.AccountCode, error) {
	if code := r.items[r.key(userID, purpose)]; code != nil {
		copied := *code
		return &copied, nil
	}
	return nil, nil
}

func (r *accountCodes) ClaimAttempt(_ context.Context, id model.ID, max int, now time.Time) (bool, error) {
	for _, code := range r.items {
		if code.ID == id && code.Attempts < max && code.ExpiresAt.After(now) {
			code.Attempts++
			return true, nil
		}
	}
	return false, nil
}

func (r *accountCodes) Consume(_ context.Context, id model.ID) (bool, error) {
	for key, code := range r.items {
		if code.ID == id {
			delete(r.items, key)
			return true, nil
		}
	}
	return false, nil
}

func (r *accountCodes) only(t *testing.T) *model.AccountCode {
	t.Helper()
	if len(r.items) != 1 {
		t.Fatalf("expected one stored code, got %d", len(r.items))
	}
	for _, code := range r.items {
		return code
	}
	return nil
}

type recordingMail struct {
	sent []model.EmailMessage
	fail error
}

func (m *recordingMail) Send(_ context.Context, message model.EmailMessage) error {
	if m.fail != nil {
		return m.fail
	}
	m.sent = append(m.sent, message)
	return nil
}

func TestEmailChangeNeedsThePasswordAndTheCode(t *testing.T) {
	f := newAccountFixture(t, accountUser(t))
	f.users.user.EmailVerified = true
	notices := &notificationFake{}
	f.uc.WithEmailChange(f.users, notices, checkoutTx{})
	ctx, id := context.Background(), f.users.user.ID
	ask := func(email, password string) error {
		return f.uc.RequestEmailChange(ctx, id, model.ChangeEmailRequest{NewEmail: email, Password: password})
	}

	if err := ask("new@example.com", "wrong"); !errors.Is(err, domain.ErrCurrentPasswordIncorrect) {
		t.Fatalf("wrong password: %v", err)
	}
	if err := ask(" ADA@example.com", "abc12345"); !errors.Is(err, domain.ErrEmailUnchanged) {
		t.Fatalf("the same address: %v", err)
	}
	if len(f.mail.sent) != 0 {
		t.Fatalf("no code should be sent yet: %+v", f.mail.sent)
	}
	if err := f.uc.RequestPasswordReset(ctx, "ada@example.com"); err != nil {
		t.Fatal(err)
	}
	f.nextKey = "654321"
	if err := ask(" New@Example.com ", "abc12345"); err != nil {
		t.Fatal(err)
	}
	if sent := f.mail.sent[1]; sent.To != "new@example.com" || !strings.Contains(sent.Text, "654321") {
		t.Fatalf("the code goes to the new address, got %+v", sent)
	}
	if _, err := f.uc.ConfirmEmailChange(ctx, id, "123456"); !errors.Is(err, domain.ErrInvalidAccountCode) {
		t.Fatalf("a reset code must not change the address: %v", err)
	}
	if f.users.user.Email != "ada@example.com" {
		t.Fatal("the address changed without its code")
	}
	user, err := f.uc.ConfirmEmailChange(ctx, id, "654321")
	if err != nil || user.Email != "new@example.com" || !user.EmailVerified {
		t.Fatalf("user %+v, err %v", user, err)
	}
	if len(f.codes.items) != 0 {
		t.Fatal("codes mailed to the old address must stop working")
	}
	if len(notices.created) != 1 || notices.created[0].EmailTo != "ada@example.com" ||
		notices.created[0].Data["email"] != "n***@example.com" {
		t.Fatalf("notice = %+v", notices.created)
	}
}

func (s *accountUsers) ChangeEmail(_ context.Context, _ model.ID, from, to string, at time.Time) error {
	if s.user.Email != from {
		return domain.ErrNotFound
	}
	s.user.Email, s.user.EmailVerified, s.user.EmailVerifiedAt = to, true, &at
	return nil
}
