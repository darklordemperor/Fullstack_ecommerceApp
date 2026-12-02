package usecase

import (
	"context"
	"errors"
	"testing"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

func validAddressRequest() model.AddressRequest {
	return model.AddressRequest{
		RecipientName: "Ada Lovelace", Phone: "081-234-5678",
		Line1: "99/1 Sukhumvit Rd", Subdistrict: "Khlong Toei",
		District: "Khlong Toei", Province: "Bangkok", PostalCode: "10110",
	}
}

func TestNormalizeAddressRequest(t *testing.T) {
	req, fields := NormalizeAddressRequest(validAddressRequest())
	if len(fields) != 0 {
		t.Fatalf("expected a valid request, got %v", fields)
	}
	if req.Phone != "0812345678" {
		t.Fatalf("phone separators should be removed, got %q", req.Phone)
	}

	international := validAddressRequest()
	international.Phone = "+66 81 234 5678"
	if req, fields := NormalizeAddressRequest(international); len(fields) != 0 || req.Phone != "0812345678" {
		t.Fatalf("+66 numbers should become local numbers, got %q %v", req.Phone, fields)
	}

	_, fields = NormalizeAddressRequest(model.AddressRequest{Phone: "12345", PostalCode: "1011"})
	for _, field := range []string{
		"recipient_name", "phone", "line1", "subdistrict", "district", "province", "postal_code",
	} {
		if fields[field] == "" {
			t.Fatalf("expected a %s error, got %v", field, fields)
		}
	}
}

func TestAddressBookCreateKeepsOneDefaultAndMirrorsIt(t *testing.T) {
	store := newAddressStore(&model.User{ID: model.NewID(), Name: "Ada", Lastname: "Lovelace"})
	uc := NewAddressUsecase(store, store)
	ctx := context.Background()

	first, err := uc.Create(ctx, store.user.ID, validAddressRequest())
	if err != nil {
		t.Fatal(err)
	}
	if !first.IsDefault || first.NeedsReview {
		t.Fatalf("first complete entry should be the default, got %+v", first)
	}
	if store.user.Address != "99/1 Sukhumvit Rd, Khlong Toei, Khlong Toei, Bangkok 10110" {
		t.Fatalf("legacy mirror should follow the default, got %q", store.user.Address)
	}

	office := validAddressRequest()
	office.Line1 = "1 Silom Rd"
	second, err := uc.Create(ctx, store.user.ID, office)
	if err != nil {
		t.Fatal(err)
	}
	if second.IsDefault {
		t.Fatal("a second entry should not take the default unless asked")
	}

	office.Line1 = "2 Silom Rd"
	office.IsDefault = true
	third, err := uc.Create(ctx, store.user.ID, office)
	if err != nil {
		t.Fatal(err)
	}
	book, _ := uc.List(ctx, store.user.ID)
	if len(book) != 3 || book[0].ID != third.ID || countDefaults(book) != 1 {
		t.Fatalf("requested default should be the only default and listed first: %+v", book)
	}
	if store.user.Address != third.Formatted() {
		t.Fatalf("mirror should move with the default, got %q", store.user.Address)
	}
}

func TestAddressBookRejectsInvalidAndFullBooks(t *testing.T) {
	store := newAddressStore(&model.User{ID: model.NewID()})
	uc := NewAddressUsecase(store, store)
	ctx := context.Background()

	if _, err := uc.Create(ctx, store.user.ID, model.AddressRequest{}); !errors.Is(err, domain.ErrInvalidAddress) {
		t.Fatalf("expected ErrInvalidAddress, got %v", err)
	}
	for i := 0; i < model.MaxAddresses; i++ {
		if _, err := uc.Create(ctx, store.user.ID, validAddressRequest()); err != nil {
			t.Fatal(err)
		}
	}
	if _, err := uc.Create(ctx, store.user.ID, validAddressRequest()); !errors.Is(err, domain.ErrAddressBookFull) {
		t.Fatalf("expected ErrAddressBookFull, got %v", err)
	}
}

func TestAddressBookDeleteDefaultPromotesLatestEntry(t *testing.T) {
	store := newAddressStore(&model.User{ID: model.NewID()})
	uc := NewAddressUsecase(store, store)
	clock := time.Date(2026, 11, 30, 9, 0, 0, 0, time.UTC)
	uc.now = func() time.Time { clock = clock.Add(time.Minute); return clock }
	ctx := context.Background()

	home, _ := uc.Create(ctx, store.user.ID, validAddressRequest())
	older, _ := uc.Create(ctx, store.user.ID, validAddressRequest())
	newer, _ := uc.Create(ctx, store.user.ID, validAddressRequest())
	_ = older

	book, err := uc.Delete(ctx, store.user.ID, home.ID)
	if err != nil {
		t.Fatal(err)
	}
	if len(book) != 2 || book[0].ID != newer.ID || !book[0].IsDefault || countDefaults(book) != 1 {
		t.Fatalf("most recently updated entry should become default: %+v", book)
	}

	book, err = uc.Delete(ctx, store.user.ID, book[0].ID)
	if err != nil {
		t.Fatal(err)
	}
	book, err = uc.Delete(ctx, store.user.ID, book[0].ID)
	if err != nil || len(book) != 0 || store.user.Address != "" {
		t.Fatalf("empty book should clear the mirror, got %+v %q %v", book, store.user.Address, err)
	}
	if _, err := uc.SetDefault(ctx, store.user.ID, home.ID); !errors.Is(err, domain.ErrAddressNotFound) {
		t.Fatalf("expected ErrAddressNotFound, got %v", err)
	}
}

func TestAddressBookUpdateKeepsDefaultAndCreationTime(t *testing.T) {
	store := newAddressStore(&model.User{ID: model.NewID()})
	uc := NewAddressUsecase(store, store)
	ctx := context.Background()
	created, _ := uc.Create(ctx, store.user.ID, validAddressRequest())

	change := validAddressRequest()
	change.Line1 = "100 Rama IV Rd"
	updated, err := uc.Update(ctx, store.user.ID, created.ID, change)
	if err != nil {
		t.Fatal(err)
	}
	if !updated.IsDefault || !updated.CreatedAt.Equal(created.CreatedAt) || updated.Line1 != "100 Rama IV Rd" {
		t.Fatalf("update should keep default and creation time: %+v", updated)
	}
	if _, err := uc.Update(ctx, store.user.ID, model.NewID(), change); !errors.Is(err, domain.ErrAddressNotFound) {
		t.Fatalf("expected ErrAddressNotFound, got %v", err)
	}
}

func TestAddressBookRetriesConcurrentWrites(t *testing.T) {
	store := newAddressStore(&model.User{ID: model.NewID()})
	store.conflicts = 1
	uc := NewAddressUsecase(store, store)

	if _, err := uc.Create(context.Background(), store.user.ID, validAddressRequest()); err != nil {
		t.Fatalf("one lost race should be retried, got %v", err)
	}
	if len(store.user.Addresses) != 1 {
		t.Fatalf("expected one saved entry, got %d", len(store.user.Addresses))
	}

	store.conflicts = addressSaveAttempts
	if _, err := uc.Create(context.Background(), store.user.ID, validAddressRequest()); !errors.Is(err, domain.ErrAddressBookChanged) {
		t.Fatalf("expected ErrAddressBookChanged after repeated conflicts, got %v", err)
	}
}

func TestApplyLegacyTextKeepsBookInStepWithProfileEdits(t *testing.T) {
	store := newAddressStore(&model.User{ID: model.NewID(), Name: "Ada", Lastname: "Lovelace"})
	uc := NewAddressUsecase(store, store)
	ctx := context.Background()

	if err := uc.ApplyLegacyText(ctx, store.user.ID, " Bangkok "); err != nil {
		t.Fatal(err)
	}
	book, _ := uc.List(ctx, store.user.ID)
	if len(book) != 1 || book[0].Line1 != "Bangkok" || book[0].RecipientName != "Ada Lovelace" ||
		!book[0].IsDefault || !book[0].NeedsReview {
		t.Fatalf("legacy text should create a default entry needing review: %+v", book)
	}

	store.user.Addresses = nil
	created, _ := uc.Create(ctx, store.user.ID, validAddressRequest())
	if err := uc.ApplyLegacyText(ctx, store.user.ID, created.Formatted()); err != nil {
		t.Fatal(err)
	}
	book, _ = uc.List(ctx, store.user.ID)
	if book[0].PostalCode != "10110" {
		t.Fatal("unchanged legacy text must not discard structured fields")
	}

	if err := uc.ApplyLegacyText(ctx, store.user.ID, "Chiang Mai"); err != nil {
		t.Fatal(err)
	}
	book, _ = uc.List(ctx, store.user.ID)
	if len(book) != 1 || book[0].Line1 != "Chiang Mai" || book[0].PostalCode != "" ||
		book[0].Phone != "0812345678" || !book[0].NeedsReview {
		t.Fatalf("new legacy text should replace the location but keep recipient and phone: %+v", book)
	}
}

func TestShippingAddressFor(t *testing.T) {
	home := model.Address{
		ID: model.NewID(), RecipientName: "Ada", Phone: "0812345678", Line1: "Home",
		Province: "Bangkok", PostalCode: "10110", IsDefault: true,
	}
	office := model.Address{ID: model.NewID(), RecipientName: "Ada", Phone: "0812345678", Line1: "Office"}
	user := &model.User{
		Name: "Ada", Lastname: "Lovelace", Address: "Legacy text",
		Addresses: []model.Address{office, home},
	}

	snapshot, err := ShippingAddressFor(user, model.ID(""))
	if err != nil || snapshot.AddressID != home.ID || snapshot.Formatted() != "Home, Bangkok 10110" {
		t.Fatalf("default entry should be used, got %+v %v", snapshot, err)
	}
	snapshot, err = ShippingAddressFor(user, office.ID)
	if err != nil || snapshot.Line1 != "Office" {
		t.Fatalf("chosen entry should be used, got %+v %v", snapshot, err)
	}
	if _, err := ShippingAddressFor(user, model.NewID()); !errors.Is(err, domain.ErrAddressNotFound) {
		t.Fatalf("expected ErrAddressNotFound, got %v", err)
	}

	legacy := &model.User{Name: "Ada", Lastname: "Lovelace", Address: " Bangkok "}
	snapshot, err = ShippingAddressFor(legacy, model.ID(""))
	if err != nil || snapshot.Line1 != "Bangkok" || snapshot.RecipientName != "Ada Lovelace" {
		t.Fatalf("accounts without a book should use the legacy text, got %+v %v", snapshot, err)
	}
	if _, err := ShippingAddressFor(&model.User{}, model.ID("")); !errors.Is(err, domain.ErrDeliveryAddressRequired) {
		t.Fatalf("expected ErrDeliveryAddressRequired, got %v", err)
	}
}

func TestRegisterSeedsAddressBookFromRegistrationAddress(t *testing.T) {
	repo := &fakeUserRepo{}
	uc := newAuthUsecase(repo, newFakeRefreshRepo())

	user, err := uc.Register(context.Background(), model.RegisterRequest{
		Name: "Ada", Lastname: "Lovelace", Email: "ada@example.com",
		Address: " Bangkok ", Password: "abc12345", AcceptPrivacyPolicy: true, PrivacyPolicyVersion: model.PrivacyPolicyVersion,
	})
	if err != nil {
		t.Fatal(err)
	}
	if len(user.Addresses) != 1 || user.Addresses[0].Line1 != "Bangkok" ||
		!user.Addresses[0].IsDefault || user.Addresses[0].RecipientName != "Ada Lovelace" {
		t.Fatalf("registration address should seed the book: %+v", user.Addresses)
	}
}

func countDefaults(book []model.Address) int {
	count := 0
	for _, address := range book {
		if address.IsDefault {
			count++
		}
	}
	return count
}

// addressStore is an in-memory user record implementing both user and
// address-book ports, including the optimistic updated_at check.
type addressStore struct {
	user      *model.User
	conflicts int
}

func newAddressStore(user *model.User) *addressStore {
	user.UpdatedAt = time.Date(2026, 1, 1, 0, 0, 0, 0, time.UTC)
	return &addressStore{user: user}
}

func (s *addressStore) FindByID(context.Context, model.ID) (*model.User, error) {
	copied := *s.user
	copied.Addresses = append([]model.Address(nil), s.user.Addresses...)
	for i := range copied.Addresses {
		copied.Addresses[i].NeedsReview = !copied.Addresses[i].Complete()
	}
	return &copied, nil
}

func (s *addressStore) SaveAddresses(
	_ context.Context,
	_ model.ID,
	expectedUpdatedAt time.Time,
	addresses []model.Address,
	legacyAddress string,
	now time.Time,
) (bool, error) {
	if s.conflicts > 0 {
		s.conflicts--
		s.user.UpdatedAt = s.user.UpdatedAt.Add(time.Second)
		return false, nil
	}
	if !s.user.UpdatedAt.Equal(expectedUpdatedAt) {
		return false, nil
	}
	s.user.Addresses = append([]model.Address(nil), addresses...)
	s.user.Address = legacyAddress
	if !now.After(s.user.UpdatedAt) {
		now = s.user.UpdatedAt.Add(time.Millisecond)
	}
	s.user.UpdatedAt = now
	return true, nil
}

func (s *addressStore) Create(context.Context, *model.User) error { return nil }
func (s *addressStore) FindByEmail(context.Context, string) (*model.User, error) {
	return nil, nil
}
func (s *addressStore) FindAll(context.Context) ([]model.User, error)   { return nil, nil }
func (s *addressStore) SetBanned(context.Context, model.ID, bool) error { return nil }
func (s *addressStore) UpdateProfile(context.Context, model.ID, model.UpdateProfileRequest) error {
	return nil
}
func (s *addressStore) ApplySeller(context.Context, model.ID, model.SellerApplyRequest) error {
	return nil
}
func (s *addressStore) ApproveSeller(context.Context, model.ID) error              { return nil }
func (*addressStore) MarkEmailVerified(context.Context, model.ID, time.Time) error { return nil }

func (s *addressStore) UpdatePassword(context.Context, model.ID, string, time.Time) error {
	return nil
}

func (*addressStore) Page(context.Context, model.PageRequest, model.UserListFilter) ([]model.User, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}
