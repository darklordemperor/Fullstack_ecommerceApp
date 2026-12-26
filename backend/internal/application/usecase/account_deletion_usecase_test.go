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

func TestDeleteAccount(t *testing.T) {
	tests := []struct {
		name     string
		role     []string
		password string
		orders   []model.Order
		refunds  []model.RefundRequest
		wantErr  error
	}{
		{name: "wrong password", password: "wrong-pass1", wantErr: domain.ErrCurrentPasswordIncorrect},
		{name: "admin", role: []string{"customer", "admin"}, wantErr: domain.ErrAdminAccountDeletion},
		{name: "seller", role: []string{"customer", "seller"}, wantErr: domain.ErrSellerAccountDeletion},
		{
			name:    "pending payment order",
			orders:  []model.Order{{Status: model.OrderStatusPendingPayment}},
			wantErr: domain.ErrAccountHasOpenActivity,
		},
		{
			name:    "shipped order",
			orders:  []model.Order{{Status: model.OrderStatusDelivered}, {Status: model.OrderStatusShipped}},
			wantErr: domain.ErrAccountHasOpenActivity,
		},
		{
			name:    "refund awaiting provider",
			orders:  []model.Order{{Status: model.OrderStatusDelivered}},
			refunds: []model.RefundRequest{{Status: model.RefundStatusApprovedPendingProvider}},
			wantErr: domain.ErrAccountHasOpenActivity,
		},
		{
			name: "finished history only",
			orders: []model.Order{
				{Status: model.OrderStatusDelivered}, {Status: model.OrderStatusCancelled},
				{Status: model.OrderStatusRefunded},
			},
			refunds: []model.RefundRequest{
				{Status: model.RefundStatusCompleted}, {Status: model.RefundStatusRejected},
			},
		},
	}
	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			user := accountUser(t)
			if tt.role != nil {
				user.Role = tt.role
			}
			password := tt.password
			if password == "" {
				password = "abc12345"
			}
			erasure := &erasureFake{}
			tx := &countingTx{}
			uc := NewAccountDeletionUsecase(
				&accountUsers{user: user},
				&deletionOrders{orders: tt.orders},
				&deletionRefunds{refunds: tt.refunds},
				erasure, tx,
			)

			err := uc.DeleteAccount(context.Background(), user.ID, password)
			if !errors.Is(err, tt.wantErr) {
				t.Fatalf("expected %v, got %v", tt.wantErr, err)
			}
			if tt.wantErr != nil {
				if erasure.calls != 0 {
					t.Fatal("a refused deletion must not erase anything")
				}
				return
			}
			if erasure.calls != 1 || erasure.userID != user.ID || tx.calls != 1 || !erasure.inTx {
				t.Fatalf("expected one erasure inside a transaction: %+v tx=%d", erasure, tx.calls)
			}
			if bcrypt.CompareHashAndPassword([]byte(erasure.passwordHash), []byte("abc12345")) == nil {
				t.Fatal("the stored password must stop matching")
			}
		})
	}
}

func TestDeleteAccountUnknownOrAlreadyDeleted(t *testing.T) {
	uc := NewAccountDeletionUsecase(&accountUsers{}, &deletionOrders{}, &deletionRefunds{}, &erasureFake{}, &countingTx{})
	if err := uc.DeleteAccount(context.Background(), model.NewID(), "abc12345"); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("expected ErrNotFound, got %v", err)
	}
	user := accountUser(t)
	deletedAt := time.Now()
	user.DeletedAt = &deletedAt
	uc = NewAccountDeletionUsecase(&accountUsers{user: user}, &deletionOrders{}, &deletionRefunds{}, &erasureFake{}, &countingTx{})
	if err := uc.DeleteAccount(context.Background(), user.ID, "abc12345"); !errors.Is(err, domain.ErrNotFound) {
		t.Fatalf("a deleted account cannot be deleted again, got %v", err)
	}
}

type txMarker struct{}

type countingTx struct{ calls int }

func (c *countingTx) WithinTransaction(ctx context.Context, fn func(context.Context) error) error {
	c.calls++
	return fn(context.WithValue(ctx, txMarker{}, true))
}

type erasureFake struct {
	calls        int
	userID       model.ID
	passwordHash string
	inTx         bool
	photos       []string
	chatPhotos   []string
	inUse        map[string]bool
}

func (e *erasureFake) ReviewPhotoURLs(context.Context, model.ID) ([]string, error) {
	return e.photos, nil
}

func (e *erasureFake) PrivatePhotoURLs(context.Context, model.ID) ([]string, error) {
	return e.chatPhotos, nil
}

func (e *erasureFake) ReviewPhotosInUse(context.Context, []string) (map[string]bool, error) {
	return e.inUse, nil
}

func (e *erasureFake) EraseAccount(ctx context.Context, userID model.ID, _ time.Time, hash string) error {
	e.calls++
	e.userID = userID
	e.passwordHash = hash
	e.inTx = ctx.Value(txMarker{}) == true
	return nil
}

type deletionOrders struct {
	domain.OrderRepository
	orders []model.Order
}

func (d *deletionOrders) FindByCustomer(context.Context, model.ID) ([]model.Order, error) {
	return d.orders, nil
}

type deletionRefunds struct {
	domain.RefundRepository
	refunds []model.RefundRequest
}

func (d *deletionRefunds) FindByCustomer(context.Context, model.ID) ([]model.RefundRequest, error) {
	return d.refunds, nil
}

func (c *countingTx) WithinTransactionThen(ctx context.Context, fn func(context.Context) error, applied func()) error {
	if err := c.WithinTransaction(ctx, fn); err != nil {
		return err
	}
	applied()
	return nil
}
