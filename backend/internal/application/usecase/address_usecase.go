package usecase

import (
	"context"
	"regexp"
	"sort"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// addressSaveAttempts bounds optimistic-concurrency retries. A conflict means
// another write to the same user record landed between our read and write.
const addressSaveAttempts = 3

var (
	thaiPhonePattern  = regexp.MustCompile(`^0[0-9]{8,9}$`)
	postalCodePattern = regexp.MustCompile(`^[0-9]{5}$`)
	phoneSeparators   = strings.NewReplacer(" ", "", "-", "", "(", "", ")", "", ".", "")
)

// AddressUsecase owns the customer address book: validation, the single
// default entry, the legacy single-address mirror and the size limit.
type AddressUsecase struct {
	users domain.UserRepository
	book  domain.AddressBookRepository
	now   func() time.Time
}

func NewAddressUsecase(users domain.UserRepository, book domain.AddressBookRepository) *AddressUsecase {
	return &AddressUsecase{users: users, book: book, now: func() time.Time { return time.Now().UTC() }}
}

// NormalizeAddressRequest trims every field, normalizes the phone number to
// its local 0-prefixed digits and returns field errors keyed by JSON name.
// Every structured field is required for entries saved through the API.
func NormalizeAddressRequest(req model.AddressRequest) (model.AddressRequest, map[string]string) {
	req.RecipientName = strings.TrimSpace(req.RecipientName)
	req.Line1 = strings.TrimSpace(req.Line1)
	req.Line2 = strings.TrimSpace(req.Line2)
	req.Subdistrict = strings.TrimSpace(req.Subdistrict)
	req.District = strings.TrimSpace(req.District)
	req.Province = strings.TrimSpace(req.Province)
	req.PostalCode = strings.TrimSpace(req.PostalCode)
	req.Phone = normalizePhone(req.Phone)

	fields := map[string]string{}
	requireText := func(field, value string, maxLength int) {
		length := len([]rune(value))
		if length == 0 {
			fields[field] = field + " is required"
		} else if length > maxLength {
			fields[field] = field + " is too long"
		}
	}
	requireText("recipient_name", req.RecipientName, 100)
	requireText("line1", req.Line1, 200)
	requireText("subdistrict", req.Subdistrict, 100)
	requireText("district", req.District, 100)
	requireText("province", req.Province, 100)
	if len([]rune(req.Line2)) > 200 {
		fields["line2"] = "line2 is too long"
	}
	if !thaiPhonePattern.MatchString(req.Phone) {
		fields["phone"] = "phone must be a Thai number such as 0812345678"
	}
	if !postalCodePattern.MatchString(req.PostalCode) {
		fields["postal_code"] = "postal_code must be 5 digits"
	}
	return req, fields
}

func normalizePhone(phone string) string {
	phone = phoneSeparators.Replace(strings.TrimSpace(phone))
	if strings.HasPrefix(phone, "+66") {
		phone = "0" + strings.TrimPrefix(phone, "+66")
	}
	return phone
}

// List returns the book with the default entry first.
func (u *AddressUsecase) List(ctx context.Context, userID model.ID) ([]model.Address, error) {
	user, err := u.loadUser(ctx, userID)
	if err != nil {
		return nil, err
	}
	return orderedAddresses(user.Addresses), nil
}

// Create adds an entry. The first entry, or one requested as default, becomes
// the default.
func (u *AddressUsecase) Create(
	ctx context.Context,
	userID model.ID,
	req model.AddressRequest,
) (*model.Address, error) {
	req, fields := NormalizeAddressRequest(req)
	if len(fields) > 0 {
		return nil, domain.ErrInvalidAddress
	}
	var created model.Address
	err := u.mutate(ctx, userID, func(_ *model.User, book []model.Address, now time.Time) ([]model.Address, error) {
		if len(book) >= model.MaxAddresses {
			return nil, domain.ErrAddressBookFull
		}
		created = addressFromRequest(model.NewID(), req, now)
		created.CreatedAt = now
		book = append(book, created)
		if req.IsDefault || len(book) == 1 {
			book = withDefault(book, created.ID)
		}
		return book, nil
	})
	if err != nil {
		return nil, err
	}
	return u.find(ctx, userID, created.ID)
}

// Update replaces an entry's fields. Clearing is_default on the current
// default is ignored: choose another default instead.
func (u *AddressUsecase) Update(
	ctx context.Context,
	userID, addressID model.ID,
	req model.AddressRequest,
) (*model.Address, error) {
	req, fields := NormalizeAddressRequest(req)
	if len(fields) > 0 {
		return nil, domain.ErrInvalidAddress
	}
	err := u.mutate(ctx, userID, func(_ *model.User, book []model.Address, now time.Time) ([]model.Address, error) {
		index := addressIndex(book, addressID)
		if index < 0 {
			return nil, domain.ErrAddressNotFound
		}
		updated := addressFromRequest(addressID, req, now)
		updated.CreatedAt = book[index].CreatedAt
		updated.IsDefault = book[index].IsDefault
		book[index] = updated
		if req.IsDefault {
			book = withDefault(book, addressID)
		}
		return book, nil
	})
	if err != nil {
		return nil, err
	}
	return u.find(ctx, userID, addressID)
}

// Delete removes an entry. When it was the default, the most recently
// updated remaining entry becomes the default.
func (u *AddressUsecase) Delete(ctx context.Context, userID, addressID model.ID) ([]model.Address, error) {
	err := u.mutate(ctx, userID, func(_ *model.User, book []model.Address, _ time.Time) ([]model.Address, error) {
		index := addressIndex(book, addressID)
		if index < 0 {
			return nil, domain.ErrAddressNotFound
		}
		wasDefault := book[index].IsDefault
		book = append(book[:index], book[index+1:]...)
		if wasDefault && len(book) > 0 {
			latest := 0
			for i := range book {
				if book[i].UpdatedAt.After(book[latest].UpdatedAt) {
					latest = i
				}
			}
			book = withDefault(book, book[latest].ID)
		}
		return book, nil
	})
	if err != nil {
		return nil, err
	}
	return u.List(ctx, userID)
}

// SetDefault makes one entry the default.
func (u *AddressUsecase) SetDefault(ctx context.Context, userID, addressID model.ID) ([]model.Address, error) {
	err := u.mutate(ctx, userID, func(_ *model.User, book []model.Address, _ time.Time) ([]model.Address, error) {
		if addressIndex(book, addressID) < 0 {
			return nil, domain.ErrAddressNotFound
		}
		return withDefault(book, addressID), nil
	})
	if err != nil {
		return nil, err
	}
	return u.List(ctx, userID)
}

// ApplyLegacyText keeps the book consistent with the legacy single-address
// profile field still edited by older clients. The text replaces the
// default entry's location (recipient and phone are kept) or becomes the first
// entry. Such an entry has no structured fields, so it needs review.
func (u *AddressUsecase) ApplyLegacyText(ctx context.Context, userID model.ID, text string) error {
	text = strings.TrimSpace(text)
	if text == "" {
		return nil
	}
	return u.mutate(ctx, userID, func(user *model.User, book []model.Address, now time.Time) ([]model.Address, error) {
		index := defaultIndex(book)
		if index < 0 {
			return []model.Address{legacyAddress(user, text, now)}, nil
		}
		if book[index].Formatted() == text {
			return book, nil
		}
		entry := book[index]
		entry.Line1, entry.Line2 = text, ""
		entry.Subdistrict, entry.District, entry.Province, entry.PostalCode = "", "", "", ""
		entry.UpdatedAt = now
		book[index] = entry
		return book, nil
	})
}

// ShippingAddressFor resolves the delivery snapshot for a checkout: the
// requested entry, else the default entry, else the legacy free-text address
// of accounts without a book. Legacy-style entries without a phone are still
// accepted so existing customers can check out; clients prompt them to
// complete the entry through needs_review.
func ShippingAddressFor(user *model.User, addressID model.ID) (model.ShippingAddress, error) {
	var snapshot model.ShippingAddress
	switch {
	case !addressID.IsZero():
		index := addressIndex(user.Addresses, addressID)
		if index < 0 {
			return model.ShippingAddress{}, domain.ErrAddressNotFound
		}
		snapshot = user.Addresses[index].Snapshot()
	case len(user.Addresses) > 0:
		index := defaultIndex(user.Addresses)
		if index < 0 {
			index = 0
		}
		snapshot = user.Addresses[index].Snapshot()
	default:
		legacy := strings.TrimSpace(user.Address)
		if legacy == "" {
			return model.ShippingAddress{}, domain.ErrDeliveryAddressRequired
		}
		snapshot = model.ShippingAddress{RecipientName: fullName(user), Line1: legacy}
	}
	if strings.TrimSpace(snapshot.Line1) == "" {
		return model.ShippingAddress{}, domain.ErrDeliveryAddressRequired
	}
	if strings.TrimSpace(snapshot.RecipientName) == "" {
		snapshot.RecipientName = fullName(user)
	}
	return snapshot, nil
}

// legacyAddress converts free text into a book entry that needs review.
func legacyAddress(user *model.User, text string, now time.Time) model.Address {
	return model.Address{
		ID: model.NewID(), RecipientName: fullName(user), Line1: text,
		IsDefault: true, NeedsReview: true, CreatedAt: now, UpdatedAt: now,
	}
}

func (u *AddressUsecase) mutate(
	ctx context.Context,
	userID model.ID,
	change func(user *model.User, book []model.Address, now time.Time) ([]model.Address, error),
) error {
	for attempt := 0; attempt < addressSaveAttempts; attempt++ {
		user, err := u.loadUser(ctx, userID)
		if err != nil {
			return err
		}
		book := append([]model.Address(nil), user.Addresses...)
		now := u.now()
		book, err = change(user, book, now)
		if err != nil {
			return err
		}
		saved, err := u.book.SaveAddresses(ctx, userID, user.UpdatedAt, book, legacyMirror(book), now)
		if err != nil {
			return err
		}
		if saved {
			return nil
		}
	}
	return domain.ErrAddressBookChanged
}

func (u *AddressUsecase) loadUser(ctx context.Context, userID model.ID) (*model.User, error) {
	user, err := u.users.FindByID(ctx, userID)
	if err != nil {
		return nil, err
	}
	if user == nil {
		return nil, domain.ErrNotFound
	}
	return user, nil
}

func (u *AddressUsecase) find(ctx context.Context, userID, addressID model.ID) (*model.Address, error) {
	book, err := u.List(ctx, userID)
	if err != nil {
		return nil, err
	}
	if index := addressIndex(book, addressID); index >= 0 {
		return &book[index], nil
	}
	return nil, domain.ErrAddressNotFound
}

func addressFromRequest(id model.ID, req model.AddressRequest, now time.Time) model.Address {
	address := model.Address{
		ID: id, RecipientName: req.RecipientName, Phone: req.Phone,
		Line1: req.Line1, Line2: req.Line2, Subdistrict: req.Subdistrict,
		District: req.District, Province: req.Province, PostalCode: req.PostalCode,
		UpdatedAt: now,
	}
	address.NeedsReview = !address.Complete()
	return address
}

// withDefault marks exactly one entry as the default.
func withDefault(book []model.Address, id model.ID) []model.Address {
	for i := range book {
		book[i].IsDefault = book[i].ID == id
	}
	return book
}

// legacyMirror is the single free-text address older clients read from the
// user record: the default entry's location, or empty without a book.
func legacyMirror(book []model.Address) string {
	if index := defaultIndex(book); index >= 0 {
		return book[index].Formatted()
	}
	return ""
}

func orderedAddresses(book []model.Address) []model.Address {
	ordered := append([]model.Address{}, book...)
	sort.SliceStable(ordered, func(i, j int) bool {
		return ordered[i].IsDefault && !ordered[j].IsDefault
	})
	return ordered
}

func addressIndex(book []model.Address, id model.ID) int {
	for i := range book {
		if book[i].ID == id {
			return i
		}
	}
	return -1
}

func defaultIndex(book []model.Address) int {
	for i := range book {
		if book[i].IsDefault {
			return i
		}
	}
	return -1
}

func fullName(user *model.User) string {
	return strings.TrimSpace(user.Name + " " + user.Lastname)
}
