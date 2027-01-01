# Why is a recently accepted authenticator code refused?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

An enrolled administrator needs a fresh time-based one-time password or a recovery code.

```mermaid
flowchart TD
    A["Claim attempt"] --> B["Time step or recovery code"]
    B --> C["Consume once"]
    B -->|Reused code| D["Reject attempt"]
```

## Follow the implementation

A stored accepted time step prevents using the same interval twice.

[two_factor_usecase.go · L259–269](../../backend/internal/application/usecase/two_factor_usecase.go#L259-L269)

```go
if len(code) == 6 {
	secret, openErr := u.open(factor.UserID, factor.Secret)
	if openErr != nil {
		return openErr
	}
	if step, ok := matchTOTP(secret, code, u.now()); ok {
		accepted, err = u.factors.AcceptStep(ctx, factor.UserID, step)
	}
} else {
	accepted, err = u.factors.UseRecoveryCode(ctx, factor.UserID, hashRecoveryCode(code))
}
```

## Outcome and limits

The attempt budget is ten per 15 minutes. Recovery codes are single-use. Changing JWT_SECRET can make encrypted authenticator material unreadable. Preserve recovery access or use the audited manager reset.

[two_factor_usecase.go · L280–286](../../backend/internal/application/usecase/two_factor_usecase.go#L280-L286)

```go
claimed, err := u.factors.ClaimAttempt(ctx, userID, twoFactorMaxAttempts, twoFactorAttemptWindow, u.now().UTC())
if err != nil {
	return err
}
if !claimed {
	return domain.ErrTwoFactorAttempts
}
```

## Check it

[Integration evidence · two_factor_integration_test.go](../../backend/internal/app/two_factor_integration_test.go)

Compare AcceptStep and UseRecoveryCode. Confirm both sit after the attempt claim. Never paste real codes into diagnostics.

Related · [Can a manager promote their own account?](admin-access.md)

---

Previous · [Why can a correct password still fail?](login.md)

Next · [Does an old access token keep working after a ban?](bearer-auth.md)
