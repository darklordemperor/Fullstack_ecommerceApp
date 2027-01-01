# Does an old access token keep working after a ban?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

A signed access token carries a subject, but a customer's account can change after sign-in.

```mermaid
flowchart TD
    A["Bearer token"] --> B["Signature and identity"]
    B --> C["Current account"]
    B -->|Deleted account| D["401 unauthorized"]
```

## Follow the implementation

Gin checks the signing method and loads account state for protected requests.

[auth.go · L75–83](../../backend/internal/adapter/http/middleware/auth.go#L75-L83)

```go
token, err := jwt.ParseWithClaims(tokenString, claims, func(token *jwt.Token) (interface{}, error) {
	if token.Method != jwt.SigningMethodHS256 {
		return nil, errors.New("unexpected signing method")
	}
	return []byte(secret), nil
})
if err != nil || !token.Valid {
	abortError(c, http.StatusUnauthorized, httpx.CodeUnauthorized, "invalid or expired token")
	return
```

## Outcome and limits

An invalid token fails authentication. Deleted accounts lose access and bans prevent continued use. The database read trades some request cost for prompt enforcement.

[auth.go · L101–114](../../backend/internal/adapter/http/middleware/auth.go#L101-L114)

```go
	return
}
if user == nil || user.Banned {
	abortError(
		c,
		http.StatusForbidden,
		httpx.CodeForbidden,
		"account is not allowed to perform this action",
	)
	return
}
if user.DeletedAt != nil {
	abortError(c, http.StatusUnauthorized, httpx.CodeUnauthorized, "account was deleted")
	return
```

## Check it

Inspect the user lookup and the deleted-account response. Distinguish invalid authentication from insufficient role.

[Read the local tests](../../backend/internal/adapter/http/middleware/auth_test.go) for the scope of the assertions.

Related · [Can any signed-in user edit a shop?](permissions.md)

---

Previous · [Why is a recently accepted authenticator code refused?](two-factor.md)

Next · [Why can a repeated refresh sign me out?](refresh.md)
