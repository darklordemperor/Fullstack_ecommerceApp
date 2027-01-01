# Can any signed-in user edit a shop?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

A customer applies for a seller account.

```mermaid
flowchart TD
    A["Authenticated account"] --> B["Seller role"]
    B --> C["Approved seller"]
    A -->|Approval missing| D["403 forbidden"]
```

## Follow the implementation

Merely accessing the seller screen does not authorize a write. The seller group checks the current account: an approved seller, or someone who works for a shop.

[application.go · L1039–1043](../../backend/internal/app/application.go#L1039-L1043)

```go
seller := api.Group(
	"/seller",
	authenticated,
	shopAccess,
)
```

## Outcome and limits

An unapproved seller receives 403. Shop staff pass only for the routes listed for them and the permissions the owner gave, and then act as the shop. This check only grants entry to the feature. Individual writes must still restrict records to the caller's shop.

[shop_access.go · L114–144](../../backend/internal/adapter/http/middleware/shop_access.go#L114-L144)

```go
func ShopAccess(users domain.UserRepository, staff ShopStaff) gin.HandlerFunc {
	return func(c *gin.Context) {
		user, err := users.FindByID(c.Request.Context(), c.MustGet("user_id").(model.ID))
		if err != nil {
			abortLookupFailed(c, err)
			return
		}
		if user == nil || user.Banned {
			abortError(c, http.StatusForbidden, httpx.CodeForbidden, "account is not allowed to perform this action")
			return
		}
		if contains(user.Role, "seller") {
			if user.SellerStatus != "approved" {
				abortError(c, http.StatusForbidden, httpx.CodeForbidden, "seller approval required")
				return
			}
			c.Next()
			return
		}
		shop, err := staff.ShopFor(c.Request.Context(), user)
		if err != nil {
			abortLookupFailed(c, err)
			return
		}
		if shop == nil {
			abortError(c, http.StatusForbidden, httpx.CodeForbidden, "insufficient role")
			return
		}
		actForShop(c, staff, shop)
	}
}
```

## Check it

Follow the seller group to ShopAccess. Compare with the seller ID passed to product updates in the inventory file guide.

[Read the local tests](../../backend/internal/adapter/http/middleware/shop_access_test.go) for the scope of the assertions.

Related · [Can yesterday's spreadsheet undo today's sales?](inventory-file.md)

---

Previous · [Does the email response mean an account exists?](password-reset.md)

Next · [Can a manager promote their own account?](admin-access.md)
