# Can I close my account with a pending order?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

A shopper wants to leave while a refund is unresolved.

```mermaid
flowchart TD
    A["Password and eligibility"] --> B["Transactional erasure"]
    B --> C["Photo cleanup"]
    A -->|Open activity| D["Block erasure"]
```

## Follow the implementation

Open activity blocks deletion. Seller and administrator accounts need a separate process.

[account_deletion_usecase.go · L85–95](../../backend/internal/application/usecase/account_deletion_usecase.go#L85-L95)

```go
if slices.Contains(user.Role, "admin") {
	return domain.ErrAdminAccountDeletion
}
if slices.Contains(user.Role, "seller") {
	return domain.ErrSellerAccountDeletion
}
if open, err := u.hasOpenActivity(ctx, userID); err != nil {
	return err
} else if open {
	return domain.ErrAccountHasOpenActivity
}
```

## Outcome and limits

Erasure anonymizes retained purchase and review history. Cleanup of unused review files follows the database work and can fail separately. The early activity check by itself cannot establish race-free behavior.

[account_deletion_usecase.go · L101–115](../../backend/internal/application/usecase/account_deletion_usecase.go#L101-L115)

```go
photos, err := u.erasure.ReviewPhotoURLs(ctx, userID)
if err != nil {
	return err
}
privatePhotos, err := u.erasure.PrivatePhotoURLs(ctx, userID)
if err != nil {
	return err
}
at := u.now()
if err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
	return u.erasure.EraseAccount(txCtx, userID, at, unusable)
}); err != nil {
	return err
}
slog.InfoContext(ctx, "account deleted by its owner", "user_id", userID.Hex())
```

## Check it

Read the open-activity check before the transaction and the later shared-photo check. Use the existing account deletion tests only with fixtures.

[Read the local tests](../../backend/internal/application/usecase/account_deletion_usecase_test.go) for the scope of the assertions.

Related · [What does a product photo store in MongoDB?](media.md)

---

Previous · [What can a customer download about themselves?](privacy-export.md)

Next · [Why can part of a Thai name match?](thai-search.md)
