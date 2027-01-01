# What can a customer download about themselves?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Identity and privacy

Registration requires the current privacy policy.

```mermaid
flowchart TD
    A["Policy acceptance"] --> B["Account activity"]
    B --> C["Versioned export"]
```

## Follow the implementation

Marketing is optional. A signed-in customer can request a personal archive that includes chat, returns, helpful votes and shop news.

[auth_usecase.go · L81–84](../../backend/internal/application/usecase/auth_usecase.go#L81-L84)

```go
if !req.AcceptPrivacyPolicy || req.PrivacyPolicyVersion != model.PrivacyPolicyVersion {
	return nil, domain.ErrPrivacyPolicyNotAccepted
}
if image := strings.TrimSpace(req.ProfileImage); image != "" {
```

## Outcome and limits

Format 22 identifies the current layout. Older exports may lack newer fields. Treat archives as private and exclude password hashes, tokens and authentication codes.

[data_export.go · L19–22](../../backend/internal/domain/model/data_export.go#L19-L22)

```go
// push_preferences and saved_vouchers, 20 added photos to return_requests
// and to the messages of support_tickets, 21 added shop_news (what a shop told
// its followers) and shop_news to push_preferences, 22 added the estimated
// delivery days to orders and cart_reminders to push_preferences.
const DataExportFormatVersion = 22
```

## Check it

Inspect the explicit export fields and privacy_usecase_test.go with synthetic data. Compare the version constant with the assembled result.

[Verification source · privacy_usecase_test.go](../../backend/internal/application/usecase/privacy_usecase_test.go)

Related · [Why does the shop get just one notification for several messages?](chat.md)

---

Previous · [Can a manager promote their own account?](admin-access.md)

Next · [Can I close my account with a pending order?](erasure.md)
