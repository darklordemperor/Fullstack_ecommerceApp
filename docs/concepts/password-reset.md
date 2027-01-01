# Does the email response mean an account exists?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

Someone tries to recover an account.

```mermaid
flowchart TD
    A["Well-formed email"] --> B["Generic acceptance"]
    B --> C["Bounded code check"]
    B -->|Unknown address| D["Same accepted response"]
```

## Follow the implementation

A well-formed request gets the same accepted result even if there is no matching address. This prevents the response from acting as an account directory.

[account_handler.go · L41–52](../../backend/internal/adapter/http/handler/account_handler.go#L41-L52)

```go
if !emailPattern.MatchString(strings.TrimSpace(req.Email)) {
	httpx.ValidationError(c, map[string]string{"email": "valid email is required"})
	return
}
if err := h.accounts.RequestPasswordReset(c.Request.Context(), req.Email); err != nil {
	respondError(c, err)
	return
}
c.JSON(http.StatusAccepted, gin.H{
	"data":    nil,
	"message": "if an account uses this email, a reset code has been sent",
})
```

## Outcome and limits

Verification claims an attempt before comparing a keyed digest. A 202 response cannot establish inbox delivery. Rate limits still apply and the development mail logger is unsuitable for real codes.

[account_usecase.go · L209–217](../../backend/internal/application/usecase/account_usecase.go#L209-L217)

```go
claimed, err := u.codes.ClaimAttempt(ctx, stored.ID, accountCodeMaxAttempts, u.now())
if err != nil {
	return nil, err
}
if !claimed || !hmac.Equal([]byte(stored.CodeHash), []byte(u.hash(purpose, user.ID, stored.Email, code))) {
	return nil, domain.ErrInvalidAccountCode
}
consumed, err := u.codes.Consume(ctx, stored.ID)
if err != nil {
```

## Check it

Check the accepted response outside the error branch and the claim before comparison. Use the local account tests without sending email.

[Read the local tests](../../backend/internal/application/usecase/account_usecase_test.go) for the scope of the assertions.

Related · [Do two replicas double the request budget?](rate-limits.md)

---

Previous · [Why can a repeated refresh sign me out?](refresh.md)

Next · [Can any signed-in user edit a shop?](permissions.md)
