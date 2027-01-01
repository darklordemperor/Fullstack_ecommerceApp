# Can a manager promote their own account?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

A manager changes another administrator's privileges.

```mermaid
flowchart TD
    A["Manager request"] --> B["Target and password checks"]
    B --> C["Audit change"]
    A -->|Self-edit| D["Refuse change"]
```

## Follow the implementation

The operation requires manager authority, confirmation with the acting password and a reason. Self-edits are refused.

[admin_access_usecase.go · L49–64](../../backend/internal/application/usecase/admin_access_usecase.go#L49-L64)

```go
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
```

## Outcome and limits

The transaction can remove sessions and records the actor, target and request context. Concurrent changes can invalidate the request. Reload access before attempting another decision.

[admin_access_usecase.go · L94–105](../../backend/internal/application/usecase/admin_access_usecase.go#L94-L105)

```go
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
```

## Check it

Inspect the self-target rejection before the credential check and verify that audit recording receives txCtx.

[Read the local tests](../../backend/internal/application/usecase/admin_access_usecase_test.go) for the scope of the assertions.

Related · [What remains after a moderator removes a chat message?](audit.md)

---

Previous · [Can any signed-in user edit a shop?](permissions.md)

Next · [What can a customer download about themselves?](privacy-export.md)
