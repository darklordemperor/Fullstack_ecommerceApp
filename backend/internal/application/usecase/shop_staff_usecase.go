package usecase

import (
	"context"
	"fmt"
	"net/mail"
	"slices"
	"strings"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
)

// ConversationFinder reads one chat.
type ConversationFinder interface {
	FindConversation(ctx context.Context, id model.ID) (*model.Conversation, error)
}

// ShopStaffUsecase lets a shop's owner give other accounts part of the shop's
// work, and keeps what they did.
type ShopStaffUsecase struct {
	staff         domain.ShopStaffRepository
	users         domain.UserRepository
	chats         ConversationFinder
	notifications domain.NotificationRepository
	tx            domain.TransactionManager
	now           func() time.Time
}

func NewShopStaffUsecase(
	staff domain.ShopStaffRepository, users domain.UserRepository, chats ConversationFinder,
	notifications domain.NotificationRepository, tx domain.TransactionManager,
) *ShopStaffUsecase {
	return &ShopStaffUsecase{
		staff: staff, users: users, chats: chats, notifications: notifications, tx: tx,
		now: func() time.Time { return time.Now().UTC() },
	}
}

func (u *ShopStaffUsecase) List(ctx context.Context, shopID model.ID) ([]model.ShopStaff, error) {
	return u.staff.List(ctx, shopID)
}

// Invite stores an invitation for an address. The answer is the same whether
// or not an account has it; an account that confirmed it is notified.
func (u *ShopStaffUsecase) Invite(
	ctx context.Context, shopID model.ID, invite model.ShopStaffInvite,
) (*model.ShopStaff, error) {
	owner, err := u.users.FindByID(ctx, shopID)
	if err != nil {
		return nil, err
	}
	if owner == nil {
		return nil, domain.ErrNotFound
	}
	email := strings.ToLower(strings.TrimSpace(invite.Email))
	address, err := mail.ParseAddress(email)
	permissions, ok := checkedPermissions(invite.Permissions)
	if err != nil || address.Address != email || len(email) > 254 || !ok || email == owner.Email {
		return nil, domain.ErrInvalidStaff
	}
	current, err := u.staff.List(ctx, shopID)
	if err != nil {
		return nil, err
	}
	if len(current) >= model.ShopStaffMax {
		return nil, domain.ErrStaffLimit
	}
	staff := &model.ShopStaff{
		ShopID: shopID, ShopName: owner.ShopName, Email: email,
		Permissions: permissions, Status: model.StaffInvited, InvitedAt: u.now(),
	}
	err = u.tx.WithinTransaction(ctx, func(ctx context.Context) error {
		if err := u.staff.Invite(ctx, staff); err != nil {
			return err
		}
		person, err := u.users.FindByEmail(ctx, email)
		if err != nil {
			return err
		}
		if person == nil || !person.EmailVerified || !mayBeStaff(person) {
			return nil
		}
		return u.notifications.CreateMany(ctx, []model.AppNotification{{
			UserID: person.ID, Type: model.NotificationTypeStaffInvitation,
			Title:     "Invitation to work for a shop",
			Body:      owner.ShopName + " invites you to help run the shop.",
			Data:      map[string]string{"shop": owner.ShopName},
			DedupeKey: "staff_invitation:" + staff.ID.Hex(),
		}})
	})
	if err != nil {
		return nil, err
	}
	return staff, nil
}

func (u *ShopStaffUsecase) SetPermissions(ctx context.Context, shopID, id model.ID, permissions []string) error {
	checked, ok := checkedPermissions(permissions)
	if !ok {
		return domain.ErrInvalidStaff
	}
	return foundOr404(u.staff.SetPermissions(ctx, shopID, id, checked))
}

func (u *ShopStaffUsecase) Remove(ctx context.Context, shopID, id model.ID) error {
	return foundOr404(u.staff.Remove(ctx, shopID, id))
}

func (u *ShopStaffUsecase) Activity(
	ctx context.Context, shopID model.ID, page model.PageRequest,
) ([]model.ShopStaffActivity, model.PageMeta, error) {
	return u.staff.Activity(ctx, shopID, page)
}

// Mine returns the shop the user works for and, for a confirmed address, the
// invitations to it.
func (u *ShopStaffUsecase) Mine(ctx context.Context, userID model.ID) (*model.ShopWork, error) {
	user, err := u.user(ctx, userID)
	if err != nil {
		return nil, err
	}
	work := &model.ShopWork{Invitations: []model.ShopStaff{}}
	if work.Membership, err = u.ShopFor(ctx, user); err != nil {
		return nil, err
	}
	if user.EmailVerified && mayBeStaff(user) {
		if work.Invitations, err = u.staff.Invitations(ctx, user.Email); err != nil {
			return nil, err
		}
	}
	return work, nil
}

// Accept needs a confirmed address: otherwise anyone could register the
// invited one and get into the shop.
func (u *ShopStaffUsecase) Accept(ctx context.Context, userID, id model.ID) error {
	user, err := u.user(ctx, userID)
	if err != nil {
		return err
	}
	if !mayBeStaff(user) {
		return domain.ErrStaffNotAllowed
	}
	if !user.EmailVerified {
		return domain.ErrEmailNotVerified
	}
	return foundOr404(u.staff.Accept(ctx, id, user, u.now()))
}

// Leave ends the user's work for a shop or declines an invitation.
func (u *ShopStaffUsecase) Leave(ctx context.Context, userID, id model.ID) error {
	user, err := u.user(ctx, userID)
	if err != nil {
		return err
	}
	return foundOr404(u.staff.Leave(ctx, id, user))
}

// ShopFor returns the shop the user works for, with its current name; nil for
// none, for a seller, who has a shop of their own, and while the shop itself
// may not sell.
func (u *ShopStaffUsecase) ShopFor(ctx context.Context, user *model.User) (*model.ShopStaff, error) {
	if !mayBeStaff(user) {
		return nil, nil
	}
	staff, err := u.staff.Working(ctx, user.ID)
	if err != nil || staff == nil {
		return nil, err
	}
	owner, err := u.users.FindByID(ctx, staff.ShopID)
	if err != nil {
		return nil, err
	}
	if owner == nil || owner.Banned || owner.DeletedAt != nil ||
		!slices.Contains(owner.Role, "seller") || owner.SellerStatus != "approved" {
		return nil, nil
	}
	staff.ShopName = owner.ShopName
	return staff, nil
}

// ShopForChat returns the shop for which the user may take part in the
// conversation; nil when they take part as themselves or not at all.
func (u *ShopStaffUsecase) ShopForChat(ctx context.Context, userID, conversationID model.ID) (*model.ShopStaff, error) {
	working, err := u.staff.Working(ctx, userID)
	if err != nil || working == nil {
		return nil, err
	}
	conversation, err := u.chats.FindConversation(ctx, conversationID)
	if err != nil || conversation == nil || conversation.CustomerID == userID || conversation.SellerID != working.ShopID {
		return nil, err
	}
	user, err := u.user(ctx, userID)
	if err != nil {
		return nil, err
	}
	return u.ShopFor(ctx, user)
}

// Record keeps what a staff member did for the owner to read.
func (u *ShopStaffUsecase) Record(ctx context.Context, staff *model.ShopStaff, action, targetID string) error {
	return u.staff.Record(ctx, &model.ShopStaffActivity{
		ShopID: staff.ShopID, UserID: staff.UserID, Name: staff.Name,
		Action: action, TargetID: targetID, CreatedAt: u.now(),
	})
}

func (u *ShopStaffUsecase) user(ctx context.Context, id model.ID) (*model.User, error) {
	user, err := u.users.FindByID(ctx, id)
	if err != nil {
		return nil, fmt.Errorf("read user: %w", err)
	}
	if user == nil {
		return nil, domain.ErrNotFound
	}
	return user, nil
}

// mayBeStaff leaves out administrators and accounts with their own shop.
func mayBeStaff(user *model.User) bool {
	return !slices.Contains(user.Role, "admin") && !slices.Contains(user.Role, "seller")
}

// checkedPermissions returns the known permissions in one order, each once.
func checkedPermissions(permissions []string) ([]string, bool) {
	known := []string{model.StaffProducts, model.StaffOrders, model.StaffCustomers}
	for _, permission := range permissions {
		if !slices.Contains(known, permission) {
			return nil, false
		}
	}
	checked := slices.DeleteFunc(known, func(permission string) bool {
		return !slices.Contains(permissions, permission)
	})
	return checked, len(checked) > 0
}

func foundOr404(found bool, err error) error {
	if err == nil && !found {
		return domain.ErrNotFound
	}
	return err
}
