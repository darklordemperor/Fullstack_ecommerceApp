# Why can a correct password still fail?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

A returning administrator submits an email and password.

```mermaid
flowchart TD
    A["Password comparison"] --> B["Account and second step"]
    B --> C["Issue session"]
    B -->|Banned account| D["Deny access"]
```

## Follow the implementation

The server compares the stored bcrypt hash and uses the same invalid-credentials result for missing users and wrong passwords.

[auth_usecase.go · L136–145](../../backend/internal/application/usecase/auth_usecase.go#L136-L145)

```go
user, err := u.users.FindByEmail(ctx, email)
if err != nil {
	return Tokens{}, nil, err
}
if user == nil || bcrypt.CompareHashAndPassword([]byte(user.Password), []byte(password)) != nil {
	return Tokens{}, nil, domain.ErrInvalidCredentials
}
if user.Banned {
	return Tokens{}, nil, domain.ErrAccountBanned
}
```

## Outcome and limits

A ban or an outstanding second step prevents issuance. Login is also rate limited. A sign-in on a device name the account does not know also leaves a notice; a failed notice never blocks the sign-in. A password match alone does not establish administrative access.

[auth_usecase.go · L146–158](../../backend/internal/application/usecase/auth_usecase.go#L146-L158)

```go
if u.secondStep != nil {
	if err := u.secondStep(ctx, user.ID, code); err != nil {
		return Tokens{}, nil, err
	}
}
session := model.Session{ID: model.NewID(), Device: device, SignedInAt: time.Now()}
tokens, user, err := u.issueTokens(ctx, user, session)
if err == nil && u.signedIn != nil {
	if noticeErr := u.signedIn(ctx, user.ID, session); noticeErr != nil {
		slog.ErrorContext(ctx, "sign-in notice failed", "user_id", user.ID.Hex(), "error", noticeErr)
	}
}
return tokens, user, err
```

## Check it

Trace every return before issueTokens. Check which errors can follow a successful comparison.

[Read the local tests](../../backend/internal/application/usecase/auth_usecase_test.go) for the scope of the assertions.

Related · [Do two replicas double the request budget?](rate-limits.md)

---

Previous · [Which day gets a late-night sale?](sales-report.md)

Next · [Why is a recently accepted authenticator code refused?](two-factor.md)
