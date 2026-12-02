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

func TestCreateAdminAccountCreatesStandardAdminAndAudit(t *testing.T) {
	actorID := model.NewID()
	users := &adminUserRepository{
		users: map[model.ID]*model.User{
			actorID: {
				ID: actorID, Email: "owner@example.com",
				Role: []string{"admin", "admin_manager"},
			},
		},
	}
	operations := &adminOperationsFake{}
	admin := NewAdminUsecase(users, nil, nil).
		WithOperations(operations, nil)

	created, err := admin.CreateAdminAccount(
		context.Background(),
		model.AdminActor{
			ID: actorID, RequestID: "request-123", TraceID: "trace-123",
		},
		model.CreateAdminAccountRequest{
			Name: "Ops", Lastname: "Admin", Email: "OPS@EXAMPLE.COM",
			Password: "StrongPassword123",
		},
	)
	if err != nil {
		t.Fatalf("CreateAdminAccount returned error: %v", err)
	}
	if created.Email != "ops@example.com" {
		t.Fatalf("expected normalized email, got %q", created.Email)
	}
	if len(created.Role) != 1 || created.Role[0] != "admin" {
		t.Fatalf("new account must not inherit admin_manager: %#v", created.Role)
	}
	if bcrypt.CompareHashAndPassword(
		[]byte(created.Password),
		[]byte("StrongPassword123"),
	) != nil {
		t.Fatal("password was not stored as a bcrypt hash")
	}
	if len(operations.audits) != 1 ||
		operations.audits[0].Action != "admin_account.created" ||
		operations.audits[0].ActorID != actorID ||
		operations.audits[0].TargetID != created.ID ||
		operations.audits[0].RequestID != "request-123" ||
		operations.audits[0].TraceID != "trace-123" {
		t.Fatalf("expected attributable audit entry, got %#v", operations.audits)
	}
}

func TestCreateAdminAccountRejectsWeakPassword(t *testing.T) {
	admin := NewAdminUsecase(&adminUserRepository{}, nil, nil).
		WithOperations(&adminOperationsFake{}, nil)
	_, err := admin.CreateAdminAccount(
		context.Background(),
		model.AdminActor{ID: model.NewID()},
		model.CreateAdminAccountRequest{
			Name: "Ops", Lastname: "Admin", Email: "ops@example.com",
			Password: "weakpassword",
		},
	)
	if !errors.Is(err, domain.ErrInvalidAdminAccount) {
		t.Fatalf("expected invalid admin account, got %v", err)
	}
}

func TestCreateAdminAccountRequiresManagerInTheUsecase(t *testing.T) {
	actorID := model.NewID()
	users := &adminUserRepository{
		users: map[model.ID]*model.User{
			actorID: {
				ID: actorID, Email: "admin@example.com",
				Role: []string{"admin"},
			},
		},
	}
	admin := NewAdminUsecase(users, nil, nil).
		WithOperations(&adminOperationsFake{}, nil)
	_, err := admin.CreateAdminAccount(
		context.Background(),
		model.AdminActor{ID: actorID},
		model.CreateAdminAccountRequest{
			Name: "Ops", Lastname: "Admin", Email: "ops@example.com",
			Password: "StrongPassword123",
		},
	)
	if !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("expected manager role to be required, got %v", err)
	}
}

func TestSetUserBannedAsRejectsSelfBan(t *testing.T) {
	actorID := model.NewID()
	users := &adminUserRepository{
		users: map[model.ID]*model.User{
			actorID: {ID: actorID, Email: "owner@example.com"},
		},
	}
	admin := NewAdminUsecase(users, nil, nil).
		WithOperations(&adminOperationsFake{}, nil)

	err := admin.SetUserBannedAs(
		context.Background(),
		model.AdminActor{ID: actorID},
		actorID,
		true,
	)
	if !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("expected self-ban to be forbidden, got %v", err)
	}
	if users.banCalls != 0 {
		t.Fatalf("self-ban mutated the repository %d time(s)", users.banCalls)
	}
}

func TestSetUserBannedAsProtectsOtherAdminAccounts(t *testing.T) {
	actorID := model.NewID()
	targetID := model.NewID()
	users := &adminUserRepository{
		users: map[model.ID]*model.User{
			actorID:  {ID: actorID, Email: "operator@example.com", Role: []string{"admin"}},
			targetID: {ID: targetID, Email: "owner@example.com", Role: []string{"admin", "admin_manager"}},
		},
	}
	admin := NewAdminUsecase(users, nil, nil).
		WithOperations(&adminOperationsFake{}, nil)

	err := admin.SetUserBannedAs(
		context.Background(),
		model.AdminActor{ID: actorID},
		targetID,
		true,
	)
	if !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("expected admin target to be protected, got %v", err)
	}
	if users.banCalls != 0 {
		t.Fatalf("protected admin was mutated %d time(s)", users.banCalls)
	}
}

func TestAdminOrderPageRejectsUnknownFilter(t *testing.T) {
	admin := NewAdminUsecase(&adminUserRepository{}, nil, nil).
		WithOperations(&adminOperationsFake{}, nil)
	_, err := admin.OrderPage(
		context.Background(),
		model.AdminOrderQuery{Status: "lost_in_transit"},
	)
	if !errors.Is(err, domain.ErrInvalidAdminQuery) {
		t.Fatalf("expected invalid admin query, got %v", err)
	}
}

func TestAdminAuditPageRejectsUnsafeReference(t *testing.T) {
	admin := NewAdminUsecase(&adminUserRepository{}, nil, nil).
		WithOperations(&adminOperationsFake{}, nil)
	_, err := admin.AuditPage(
		context.Background(),
		model.AdminAuditQuery{Reference: "trace id with spaces"},
	)
	if !errors.Is(err, domain.ErrInvalidAdminQuery) {
		t.Fatalf("expected invalid reference filter, got %v", err)
	}
}

func TestAdminAuditPageNormalizesExactReference(t *testing.T) {
	operations := &adminOperationsFake{}
	admin := NewAdminUsecase(&adminUserRepository{}, nil, nil).
		WithOperations(operations, nil)
	_, err := admin.AuditPage(
		context.Background(),
		model.AdminAuditQuery{Reference: "  trace-123  "},
	)
	if err != nil {
		t.Fatalf("AuditPage returned error: %v", err)
	}
	if operations.auditQuery.Reference != "trace-123" {
		t.Fatalf("reference was not normalized: %#v", operations.auditQuery)
	}
}

func TestAdminStatsUsesCompactDatabaseProjection(t *testing.T) {
	operations := &adminOperationsFake{platformStats: model.AdminPlatformStats{
		TotalUsers: 12, TotalProducts: 34, TotalOrders: 56,
		PaidGMVSatang: 789_00,
	}}
	admin := NewAdminUsecase(nil, nil, nil).WithOperations(operations, nil)

	stats, err := admin.Stats(context.Background())
	if err != nil {
		t.Fatalf("Stats returned error: %v", err)
	}
	if stats.TotalUsers != 12 || stats.TotalProducts != 34 ||
		stats.TotalOrders != 56 || stats.TotalRevenue != 789 {
		t.Fatalf("unexpected aggregate stats: %#v", stats)
	}
}

type adminUserRepository struct {
	users    map[model.ID]*model.User
	banCalls int
}

func (f *adminUserRepository) Create(_ context.Context, user *model.User) error {
	if user.ID.IsZero() {
		user.ID = model.NewID()
	}
	if f.users == nil {
		f.users = map[model.ID]*model.User{}
	}
	f.users[user.ID] = user
	return nil
}

func (f *adminUserRepository) FindByEmail(
	_ context.Context,
	email string,
) (*model.User, error) {
	for _, user := range f.users {
		if user.Email == email {
			return user, nil
		}
	}
	return nil, nil
}

func (f *adminUserRepository) FindByID(
	_ context.Context,
	id model.ID,
) (*model.User, error) {
	return f.users[id], nil
}

func (f *adminUserRepository) FindAll(context.Context) ([]model.User, error) {
	return nil, nil
}

func (f *adminUserRepository) SetBanned(
	_ context.Context,
	_ model.ID,
	_ bool,
) error {
	f.banCalls++
	return nil
}

func (*adminUserRepository) UpdateProfile(
	context.Context,
	model.ID,
	model.UpdateProfileRequest,
) error {
	return nil
}

func (*adminUserRepository) ApplySeller(
	context.Context,
	model.ID,
	model.SellerApplyRequest,
) error {
	return nil
}

func (*adminUserRepository) MarkEmailVerified(context.Context, model.ID, time.Time) error { return nil }

func (*adminUserRepository) UpdatePassword(context.Context, model.ID, string, time.Time) error {
	return nil
}

func (*adminUserRepository) ApproveSeller(
	context.Context,
	model.ID,
) error {
	return nil
}

type adminOperationsFake struct {
	audits        []*model.AdminAuditLog
	auditQuery    model.AdminAuditQuery
	platformStats model.AdminPlatformStats
}

func (f *adminOperationsFake) PlatformStats(
	context.Context,
) (*model.AdminPlatformStats, error) {
	return &f.platformStats, nil
}

func (*adminOperationsFake) Summary(
	context.Context,
) (*model.AdminOperationsSummary, error) {
	return &model.AdminOperationsSummary{}, nil
}

func (*adminOperationsFake) OrderPage(
	context.Context,
	model.AdminOrderQuery,
) (*model.AdminOrderPage, error) {
	return &model.AdminOrderPage{}, nil
}

func (*adminOperationsFake) FindCoupon(
	context.Context,
	model.ID,
) (*model.Coupon, error) {
	return nil, nil
}

func (*adminOperationsFake) CouponRedemptions(
	context.Context,
	model.ID,
	string,
	int,
	int,
) ([]model.AdminCouponRedemption, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}

func (f *adminOperationsFake) RecordAudit(
	_ context.Context,
	entry *model.AdminAuditLog,
) error {
	if entry.ID.IsZero() {
		entry.ID = model.NewID()
	}
	f.audits = append(f.audits, entry)
	return nil
}

func (f *adminOperationsFake) AuditPage(
	_ context.Context,
	query model.AdminAuditQuery,
) (*model.AdminAuditPage, error) {
	f.auditQuery = query
	return &model.AdminAuditPage{}, nil
}

func (*adminUserRepository) Page(context.Context, model.PageRequest, model.UserListFilter) ([]model.User, model.PageMeta, error) {
	return nil, model.PageMeta{}, nil
}
