package usecase

import (
	"context"
	"errors"
	"slices"
	"testing"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

const accessManagerPassword = "ManagerPassword123"

type adminAccessFixture struct {
	admin     *AdminUsecase
	users     *adminUserRepository
	ops       *adminOperationsFake
	access    *adminAccessFake
	sessions  *adminSessionsFake
	managerID model.ID
	targetID  model.ID
}

func newAdminAccessFixture(t *testing.T, targetRoles ...string) *adminAccessFixture {
	t.Helper()
	hash, err := bcrypt.GenerateFromPassword([]byte(accessManagerPassword), bcrypt.MinCost)
	if err != nil {
		t.Fatal(err)
	}
	f := &adminAccessFixture{managerID: model.NewID(), targetID: model.NewID()}
	f.users = &adminUserRepository{users: map[model.ID]*model.User{
		f.managerID: {
			ID: f.managerID, Email: "owner@example.com", Password: string(hash),
			Role: []string{"admin", "admin_manager"},
		},
		f.targetID: {ID: f.targetID, Email: "ops@example.com", Role: targetRoles},
	}}
	f.ops = &adminOperationsFake{}
	f.access = &adminAccessFake{users: f.users}
	f.sessions = &adminSessionsFake{}
	f.admin = NewAdminUsecase(f.users, nil, nil).
		WithOperations(f.ops, nil).
		WithAdminAccess(f.access, f.sessions)
	return f
}

func (f *adminAccessFixture) change(actorID model.ID, req model.AdminAccessRequest) (*model.AdminAccessChange, error) {
	if req.CurrentPassword == "" {
		req.CurrentPassword = accessManagerPassword
	}
	if req.Reason == "" {
		req.Reason = "Moved to the finance team"
	}
	return f.admin.ChangeAdminAccessAs(context.Background(),
		model.AdminActor{ID: actorID, RequestID: "request-1"}, f.targetID, req)
}

func TestChangeAdminAccessRemovesAccessEndsSessionsAndAudits(t *testing.T) {
	f := newAdminAccessFixture(t, "admin")
	change, err := f.change(f.managerID, model.AdminAccessRequest{Access: model.AdminAccessNone})
	if err != nil {
		t.Fatal(err)
	}
	if !slices.Equal(change.Role, []string{"customer"}) || !change.SessionsEnded ||
		change.PreviousAccess != model.AdminAccessAdmin {
		t.Fatalf("change = %+v", change)
	}
	if !slices.Equal(f.users.users[f.targetID].Role, []string{"customer"}) {
		t.Fatalf("stored roles = %v", f.users.users[f.targetID].Role)
	}
	if !slices.Equal(f.sessions.deleted, []model.ID{f.targetID}) {
		t.Fatalf("sessions ended for %v", f.sessions.deleted)
	}
	if len(f.ops.audits) != 1 {
		t.Fatalf("audits = %+v", f.ops.audits)
	}
	audit := f.ops.audits[0]
	if audit.Action != "admin_access.changed" || audit.TargetID != f.targetID ||
		audit.Metadata["from"] != "admin" || audit.Metadata["to"] != "none" ||
		audit.Metadata["reason"] != "Moved to the finance team" {
		t.Fatalf("audit = %+v", audit)
	}
}

func TestChangeAdminAccessKeepsOtherRolesAndPromotes(t *testing.T) {
	f := newAdminAccessFixture(t, "customer", "seller", "admin")
	change, err := f.change(f.managerID, model.AdminAccessRequest{Access: model.AdminAccessManager})
	if err != nil {
		t.Fatal(err)
	}
	want := []string{"customer", "seller", "admin", "admin_manager"}
	if !slices.Equal(change.Role, want) || change.SessionsEnded || len(f.sessions.deleted) != 0 {
		t.Fatalf("change = %+v, sessions %v", change, f.sessions.deleted)
	}
	if _, err := f.change(f.managerID, model.AdminAccessRequest{Access: model.AdminAccessNone}); err != nil {
		t.Fatal(err)
	}
	if !slices.Equal(f.users.users[f.targetID].Role, []string{"customer", "seller"}) {
		t.Fatalf("removing access must keep the other roles: %v", f.users.users[f.targetID].Role)
	}
}

func TestChangeAdminAccessUnchangedIsANoOp(t *testing.T) {
	f := newAdminAccessFixture(t, "admin")
	change, err := f.change(f.managerID, model.AdminAccessRequest{Access: model.AdminAccessAdmin})
	if err != nil || change.SessionsEnded || len(f.ops.audits) != 0 || f.access.calls != 0 {
		t.Fatalf("change %+v, err %v, audits %d, writes %d", change, err, len(f.ops.audits), f.access.calls)
	}
}

func TestChangeAdminAccessRefusals(t *testing.T) {
	cases := []struct {
		name    string
		roles   []string
		actor   func(*adminAccessFixture) model.ID
		req     model.AdminAccessRequest
		want    error
		prepare func(*adminAccessFixture)
	}{
		{name: "unknown access", roles: []string{"admin"}, req: model.AdminAccessRequest{Access: "owner"}, want: domain.ErrInvalidAdminAccess},
		{name: "short reason", roles: []string{"admin"}, req: model.AdminAccessRequest{Access: "none", Reason: "  bye  "}, want: domain.ErrInvalidAdminAccess},
		{name: "wrong password", roles: []string{"admin"}, req: model.AdminAccessRequest{Access: "none", CurrentPassword: "Wrong123456789"}, want: domain.ErrCurrentPasswordIncorrect},
		{name: "own account", roles: []string{"admin"}, actor: func(f *adminAccessFixture) model.ID { return f.targetID }, req: model.AdminAccessRequest{Access: "none"}, want: domain.ErrOwnAdminAccess},
		{name: "plain admin actor", roles: []string{"admin"}, req: model.AdminAccessRequest{Access: "none"}, want: domain.ErrForbidden,
			prepare: func(f *adminAccessFixture) { f.users.users[f.managerID].Role = []string{"admin"} }},
		{name: "customer target", roles: []string{"customer"}, req: model.AdminAccessRequest{Access: "admin"}, want: domain.ErrNotAnAdmin},
		{name: "concurrent change", roles: []string{"admin"}, req: model.AdminAccessRequest{Access: "none"}, want: domain.ErrAdminAccessChanged,
			prepare: func(f *adminAccessFixture) { f.access.stale = true }},
	}
	for _, tc := range cases {
		t.Run(tc.name, func(t *testing.T) {
			f := newAdminAccessFixture(t, tc.roles...)
			if tc.prepare != nil {
				tc.prepare(f)
			}
			actor := f.managerID
			if tc.actor != nil {
				actor = tc.actor(f)
			}
			if _, err := f.change(actor, tc.req); !errors.Is(err, tc.want) {
				t.Fatalf("err = %v, want %v", err, tc.want)
			}
			if len(f.ops.audits) != 0 || len(f.sessions.deleted) != 0 {
				t.Fatalf("a refused change must not audit or end sessions")
			}
		})
	}
}

type adminAccessFake struct {
	users *adminUserRepository
	stale bool
	calls int
}

func (f *adminAccessFake) ReplaceRoles(_ context.Context, id model.ID, from, to []string) (bool, error) {
	f.calls++
	user := f.users.users[id]
	if f.stale || user == nil || !slices.Equal(user.Role, from) {
		return false, nil
	}
	user.Role = to
	return true, nil
}

type adminSessionsFake struct {
	domain.RefreshTokenRepository
	deleted []model.ID
}

func (f *adminSessionsFake) DeleteAllForUser(_ context.Context, userID model.ID) error {
	f.deleted = append(f.deleted, userID)
	return nil
}
