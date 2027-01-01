# Why can a repeated refresh sign me out?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

A device exchanges a refresh token for a new pair.

```mermaid
flowchart TD
    A["Lookup token hash"] --> B["Reject reuse or revoke"]
    B --> C["New pair"]
    A -->|Revoked record| D["Attempt user-wide revocation"]
```

## Follow the implementation

The server looks up a hash and checks expiry and account state before rotating.

[auth_usecase.go · L166–179](../../backend/internal/application/usecase/auth_usecase.go#L166-L179)

```go
stored, err := u.refresh.FindByHash(ctx, hashToken(refreshToken))
if err != nil {
	return Tokens{}, nil, err
}
if stored == nil {
	return Tokens{}, nil, domain.ErrInvalidRefreshToken
}
if stored.Revoked {
	_ = u.refresh.RevokeAllForUser(ctx, stored.UserID)
	return Tokens{}, nil, domain.ErrInvalidRefreshToken
}
if time.Now().After(stored.ExpiresAt) {
	return Tokens{}, nil, domain.ErrInvalidRefreshToken
}
```

## Outcome and limits

Presenting a previously revoked token triggers a user-wide revocation attempt. That call discards its error. A session its owner signed out elsewhere is refused without revoking the others. The separate read and revoke calls alone do not demonstrate atomic rotation across devices.

[auth_usecase.go · L185–202](../../backend/internal/application/usecase/auth_usecase.go#L185-L202)

```go
if user == nil || user.Banned {
	_ = u.refresh.Revoke(ctx, stored.ID)
	return Tokens{}, nil, domain.ErrInvalidRefreshToken
}

session := stored.Session()
// Signed out while an earlier renewal was running, which stored this token.
// It is left as it is: revoked, the device's next try would count as theft.
if user.SessionEnded(session.ID) {
	return Tokens{}, nil, domain.ErrInvalidRefreshToken
}
if session.Device == "" {
	session.Device = device
}
if err := u.refresh.Revoke(ctx, stored.ID); err != nil {
	return Tokens{}, nil, err
}
return u.issueTokens(ctx, user, session)
```

## Check it

Compare a missing record with a revoked one. Check DeleteAllForUser in ChangePassword to see why outdated records are removed there.

[Read the local tests](../../backend/internal/application/usecase/auth_usecase_test.go) for the scope of the assertions.

Related · [What if several app requests expire together?](dio.md)

---

Previous · [Does an old access token keep working after a ban?](bearer-auth.md)

Next · [Does the email response mean an account exists?](password-reset.md)
