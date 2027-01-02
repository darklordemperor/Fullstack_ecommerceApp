# What can a customer download about themselves?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

Registration requires the current privacy policy.

```mermaid
flowchart TD
    A["Policy acceptance"] --> B["Account activity"]
    B --> C["Versioned export"]
```

## Follow the implementation

Marketing is optional. A signed-in customer can request a personal archive that includes chat, returns, helpful votes, loyalty points and shop news.

[auth_usecase.go · L81–84](../../backend/internal/application/usecase/auth_usecase.go#L81-L84)

```go
if !req.AcceptPrivacyPolicy || req.PrivacyPolicyVersion != model.PrivacyPolicyVersion {
	return nil, domain.ErrPrivacyPolicyNotAccepted
}
if image := strings.TrimSpace(req.ProfileImage); image != "" {
```

## Outcome and limits

Format 30 identifies the current layout. Older exports may lack newer fields. Treat archives as private and exclude password hashes, tokens and authentication codes.

[data_export.go · L24–31](../../backend/internal/domain/model/data_export.go#L24-L31)

```go
// one) and automatic to chat_messages, 24 added shop_sections (how a shop
// arranges its page), 25 added bundle_discount_satang to the items of orders
// and return_requests, 26 added point_lots, point_entries and
// points_discount_satang to orders, 27 added expiry_reminders to
// push_preferences, 28 added ship_by to orders, 29 added
// wishlist_shared_since, 30 added by_shop to refund_requests,
// 31 added split_from to orders.
const DataExportFormatVersion = 31
```

## Check it

Inspect the explicit export fields and privacy_usecase_test.go with synthetic data. Compare the version constant with the assembled result.

[Verification source · privacy_usecase_test.go](../../backend/internal/application/usecase/privacy_usecase_test.go)

Related · [Why does the shop get just one notification for several messages?](chat.md)

---

Previous · [Can a manager promote their own account?](admin-access.md)

Next · [Can I close my account with a pending order?](erasure.md)
