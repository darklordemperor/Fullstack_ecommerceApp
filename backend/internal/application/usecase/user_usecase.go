package usecase

import (
	"context"
	"strings"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// UserUsecase holds profile and seller-application business rules.
type UserUsecase struct {
	users     domain.UserRepository
	addresses *AddressUsecase
}

func NewUserUsecase(users domain.UserRepository) *UserUsecase {
	return &UserUsecase{users: users}
}

// WithAddressBook keeps the address book in step with the legacy
// single-address profile field that older clients still edit.
func (u *UserUsecase) WithAddressBook(addresses *AddressUsecase) *UserUsecase {
	u.addresses = addresses
	return u
}

// Profile returns the current user's profile or domain.ErrNotFound.
func (u *UserUsecase) Profile(ctx context.Context, id model.ID) (*model.User, error) {
	user, err := u.users.FindByID(ctx, id)
	if err != nil {
		return nil, err
	}
	if user == nil {
		return nil, domain.ErrNotFound
	}
	return user, nil
}

// UpdateProfile normalizes and persists profile fields, then returns the fresh
// record so the caller always reflects stored state.
func (u *UserUsecase) UpdateProfile(ctx context.Context, id model.ID, req model.UpdateProfileRequest) (*model.User, error) {
	req.Name = strings.TrimSpace(req.Name)
	req.Lastname = strings.TrimSpace(req.Lastname)
	req.Gender = strings.TrimSpace(req.Gender)
	req.Address = strings.TrimSpace(req.Address)
	req.ProfileImage = strings.TrimSpace(req.ProfileImage)
	current, err := u.Profile(ctx, id)
	if err != nil {
		return nil, err
	}
	if req.Address == "" {
		// Address-book clients omit the legacy field; keep the stored mirror.
		req.Address = current.Address
	}
	if req.ProfileImage != "" {
		// Resending an inline photo the account already has stays allowed
		// until the backfill moves it.
		kept := map[string]bool{current.ProfileImage: current.ProfileImage != ""}
		if err := checkImageReference(req.ProfileImage, kept); err != nil {
			return nil, err
		}
	}
	if err := u.users.UpdateProfile(ctx, id, req); err != nil {
		return nil, err
	}
	if u.addresses != nil {
		if err := u.addresses.ApplyLegacyText(ctx, id, req.Address); err != nil {
			return nil, err
		}
	}
	return u.Profile(ctx, id)
}

// ApplySeller records a seller application (status becomes "pending"). A
// seller account is reached by email for orders and payouts, so the address
// must be verified first.
func (u *UserUsecase) ApplySeller(ctx context.Context, id model.ID, req model.SellerApplyRequest) error {
	user, err := u.Profile(ctx, id)
	if err != nil {
		return err
	}
	if !user.EmailVerified {
		return domain.ErrEmailNotVerified
	}
	return u.users.ApplySeller(ctx, id, req)
}

// ApproveSeller grants the seller role and marks the account approved.
func (u *UserUsecase) ApproveSeller(ctx context.Context, id model.ID) error {
	return u.users.ApproveSeller(ctx, id)
}
