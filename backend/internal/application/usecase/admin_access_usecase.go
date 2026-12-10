package usecase

import (
	"context"
	"strings"
	"unicode/utf8"

	"ecommerce/backend/internal/domain"
	"ecommerce/backend/internal/domain/model"
	"golang.org/x/crypto/bcrypt"
)

const (
	roleAdmin        = "admin"
	roleAdminManager = "admin_manager"
	roleCustomer     = "customer"
)

// WithAdminAccess enables admin access management: role changes and ending
// the sessions of an admin whose access is removed.
func (u *AdminUsecase) WithAdminAccess(
	access domain.AdminAccessRepository,
	sessions domain.RefreshTokenRepository,
) *AdminUsecase {
	u.access = access
	u.sessions = sessions
	return u
}

// ChangeAdminAccessAs gives another admin plain admin access, makes them an
// admin manager, or removes admin access (none), leaving an ordinary customer
// account whose sessions are ended at once.
//
// Only an admin manager may do it, never on their own account, and only after
// re-entering their password. That also keeps at least one manager: the actor
// is a manager the change cannot touch. The change, its reason and the access
// before and after are audited in the same transaction.
func (u *AdminUsecase) ChangeAdminAccessAs(
	ctx context.Context,
	actor model.AdminActor,
	targetID model.ID,
	req model.AdminAccessRequest,
) (*model.AdminAccessChange, error) {
	if u.access == nil || u.sessions == nil || u.ops == nil {
		return nil, domain.ErrForbidden
	}
	req.Access = strings.TrimSpace(req.Access)
	req.Reason = strings.TrimSpace(req.Reason)
	if !validAdminAccessRequest(req) {
		return nil, domain.ErrInvalidAdminAccess
	}
	if actor.ID == targetID {
		return nil, domain.ErrOwnAdminAccess
	}
	actorUser, err := u.users.FindByID(ctx, actor.ID)
	if err != nil {
		return nil, err
	}
	if actorUser == nil || actorUser.Banned || !hasRole(actorUser.Role, roleAdminManager) {
		return nil, domain.ErrForbidden
	}
	if bcrypt.CompareHashAndPassword([]byte(actorUser.Password), []byte(req.CurrentPassword)) != nil {
		return nil, domain.ErrCurrentPasswordIncorrect
	}
	target, err := u.users.FindByID(ctx, targetID)
	if err != nil {
		return nil, err
	}
	if target == nil {
		return nil, domain.ErrNotFound
	}
	if !hasRole(target.Role, roleAdmin) {
		return nil, domain.ErrNotAnAdmin
	}
	previous := adminAccessOf(target.Role)
	roles := rolesWithAdminAccess(target.Role, req.Access)
	change := &model.AdminAccessChange{
		UserID: targetID, Access: req.Access, Role: roles,
		PreviousAccess: previous,
		SessionsEnded:  req.Access == model.AdminAccessNone,
	}
	if previous == req.Access {
		change.Role, change.SessionsEnded = target.Role, false
		return change, nil
	}
	write := func(txCtx context.Context) error {
		replaced, err := u.access.ReplaceRoles(txCtx, targetID, target.Role, roles)
		if err != nil {
			return err
		}
		if !replaced {
			return domain.ErrAdminAccessChanged
		}
		if change.SessionsEnded {
			if err := u.sessions.DeleteAllForUser(txCtx, targetID); err != nil {
				return err
			}
		}
		return u.ops.RecordAudit(txCtx, &model.AdminAuditLog{
			ActorID: actor.ID, ActorEmail: actorUser.Email,
			RequestID: actor.RequestID, TraceID: actor.TraceID,
			Action: "admin_access.changed", TargetType: "user", TargetID: targetID,
			Metadata: map[string]string{
				"email": target.Email, "from": previous, "to": req.Access,
				"reason": req.Reason,
			},
		})
	}
	if u.tx != nil {
		err = u.tx.WithinTransaction(ctx, write)
	} else {
		err = write(ctx)
	}
	if err != nil {
		return nil, err
	}
	return change, nil
}

func validAdminAccessRequest(req model.AdminAccessRequest) bool {
	switch req.Access {
	case model.AdminAccessAdmin, model.AdminAccessManager, model.AdminAccessNone:
	default:
		return false
	}
	reasonLength := utf8.RuneCountInString(req.Reason)
	return reasonLength >= 10 && reasonLength <= 500 && req.CurrentPassword != ""
}

func adminAccessOf(roles []string) string {
	switch {
	case hasRole(roles, roleAdmin) && hasRole(roles, roleAdminManager):
		return model.AdminAccessManager
	case hasRole(roles, roleAdmin):
		return model.AdminAccessAdmin
	default:
		return model.AdminAccessNone
	}
}

// rolesWithAdminAccess keeps the account's other roles (customer, seller) and
// sets the admin ones. An account left with no role becomes a customer.
func rolesWithAdminAccess(roles []string, access string) []string {
	next := make([]string, 0, len(roles)+2)
	for _, role := range roles {
		if role != roleAdmin && role != roleAdminManager {
			next = append(next, role)
		}
	}
	switch access {
	case model.AdminAccessAdmin:
		next = append(next, roleAdmin)
	case model.AdminAccessManager:
		next = append(next, roleAdmin, roleAdminManager)
	}
	if len(next) == 0 {
		next = append(next, roleCustomer)
	}
	return next
}
