package usecase

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"log/slog"
	"slices"
	"time"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

// AccountDeletionUsecase lets a customer delete their own account.
//
// Deletion is refused while money or goods are still moving (open orders or
// unresolved refund requests), for sellers (offboarding involves payouts and
// live listings, handled by support) and for admins. Otherwise the account's
// personal data is erased in one transaction; orders and reviews are kept with
// the customer anonymized.
type AccountDeletionUsecase struct {
	users   domain.UserRepository
	orders  domain.OrderRepository
	refunds domain.RefundRepository
	erasure domain.AccountErasureRepository
	tx      domain.TransactionManager
	now     func() time.Time
}

func NewAccountDeletionUsecase(
	users domain.UserRepository,
	orders domain.OrderRepository,
	refunds domain.RefundRepository,
	erasure domain.AccountErasureRepository,
	tx domain.TransactionManager,
) *AccountDeletionUsecase {
	return &AccountDeletionUsecase{
		users: users, orders: orders, refunds: refunds, erasure: erasure, tx: tx,
		now: func() time.Time { return time.Now().UTC() },
	}
}

// openOrderStatuses still involve payment, stock or delivery.
var openOrderStatuses = []string{
	model.OrderStatusPendingPayment, model.OrderStatusPaid,
	model.OrderStatusProcessing, model.OrderStatusShipped,
}

// DeleteAccount verifies the password, checks the blockers and erases the
// account. A wrong password is ErrCurrentPasswordIncorrect.
func (u *AccountDeletionUsecase) DeleteAccount(ctx context.Context, userID model.ID, password string) error {
	user, err := u.users.FindByID(ctx, userID)
	if err != nil {
		return err
	}
	if user == nil || user.DeletedAt != nil {
		return domain.ErrNotFound
	}
	if bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(password)) != nil {
		return domain.ErrCurrentPasswordIncorrect
	}
	if slices.Contains(user.Role, "admin") {
		return domain.ErrAdminAccountDeletion
	}
	if slices.Contains(user.Role, "seller") {
		return domain.ErrSellerAccountDeletion
	}
	if open, err := u.hasOpenActivity(ctx, userID); err != nil {
		return err
	} else if open {
		return domain.ErrAccountHasOpenActivity
	}

	unusable, err := unusablePasswordHash()
	if err != nil {
		return err
	}
	at := u.now()
	if err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
		return u.erasure.EraseAccount(txCtx, userID, at, unusable)
	}); err != nil {
		return err
	}
	slog.InfoContext(ctx, "account deleted by its owner", "user_id", userID.Hex())
	return nil
}

func (u *AccountDeletionUsecase) hasOpenActivity(ctx context.Context, userID model.ID) (bool, error) {
	orders, err := u.orders.FindByCustomer(ctx, userID)
	if err != nil {
		return false, err
	}
	for _, order := range orders {
		if slices.Contains(openOrderStatuses, order.Status) {
			return true, nil
		}
	}
	refunds, err := u.refunds.FindByCustomer(ctx, userID)
	if err != nil {
		return false, err
	}
	for _, refund := range refunds {
		if refund.Status != model.RefundStatusRejected && refund.Status != model.RefundStatusCompleted {
			return true, nil
		}
	}
	return false, nil
}

// unusablePasswordHash returns a bcrypt hash of 32 random bytes that are
// discarded, so no password can ever match the deleted account.
func unusablePasswordHash() (string, error) {
	secret := make([]byte, 32)
	if _, err := rand.Read(secret); err != nil {
		return "", err
	}
	// bcrypt reads at most 72 bytes; the 64-char hex form fits.
	hash, err := bcrypt.GenerateFromPassword([]byte(hex.EncodeToString(secret)), bcrypt.DefaultCost)
	return string(hash), err
}
