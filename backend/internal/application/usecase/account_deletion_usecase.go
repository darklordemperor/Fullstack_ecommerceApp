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
	photos  ReviewPhotoCleaner
	returns domain.ReturnRepository
	now     func() time.Time
}

// WithReturns makes an open return block deletion, like an open refund.
func (u *AccountDeletionUsecase) WithReturns(returns domain.ReturnRepository) *AccountDeletionUsecase {
	u.returns = returns
	return u
}

// ReviewPhotoCleaner deletes photo files no review or chat shows any more.
type ReviewPhotoCleaner interface {
	DeleteReviewPhotos(ctx context.Context, urls []string)
	DeletePrivatePhotos(ctx context.Context, urls []string)
}

// WithReviewPhotoCleanup deletes the erased customer's review photo files
// once erasure commits.
func (u *AccountDeletionUsecase) WithReviewPhotoCleanup(photos ReviewPhotoCleaner) *AccountDeletionUsecase {
	u.photos = photos
	return u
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
	photos, err := u.erasure.ReviewPhotoURLs(ctx, userID)
	if err != nil {
		return err
	}
	privatePhotos, err := u.erasure.PrivatePhotoURLs(ctx, userID)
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
	u.deletePhotoFiles(ctx, photos)
	if u.photos != nil {
		u.photos.DeletePrivatePhotos(ctx, privatePhotos)
	}
	return nil
}

// deletePhotoFiles removes the erased reviews' photo files unless another
// review shows the same file. The account is already erased, so a failure
// here is logged, not returned.
func (u *AccountDeletionUsecase) deletePhotoFiles(ctx context.Context, urls []string) {
	if u.photos == nil || len(urls) == 0 {
		return
	}
	inUse, err := u.erasure.ReviewPhotosInUse(ctx, urls)
	if err != nil {
		slog.WarnContext(ctx, "erased review photos kept: usage check failed", "error", err)
		return
	}
	unused := make([]string, 0, len(urls))
	for _, url := range urls {
		if !inUse[url] {
			unused = append(unused, url)
		}
	}
	u.photos.DeleteReviewPhotos(ctx, unused)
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
	if u.returns != nil {
		returns, err := u.returns.FindByCustomer(ctx, userID)
		if err != nil {
			return false, err
		}
		for _, request := range returns {
			if model.ReturnOpen(request.Status) {
				return true, nil
			}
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
