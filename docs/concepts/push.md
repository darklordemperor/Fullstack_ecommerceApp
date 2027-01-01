# Why is there an inbox item but no phone alert?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Messaging and delivery

A saved notification can target several devices.

```mermaid
flowchart TD
    A["Queued notification"] --> B["Preference check"]
    B --> C["Device delivery"]
    B -->|Category disabled| D["Skip device delivery"]
```

## Follow the implementation

The worker first checks the category, then lists the recipient's devices. PUSH_PROVIDER defaults to none.

[push_usecase.go · L166–176](../../backend/internal/application/usecase/push_usecase.go#L166-L176)

```go
prefs, err := d.preferences.Get(ctx, notification.UserID)
if err != nil {
	return "", fmt.Errorf("read push preferences: %w", err)
}
if !prefs.Allows(notification.Type) {
	return model.PushStateSkipped, nil
}
devices, err := d.tokens.ListByUser(ctx, notification.UserID)
if err != nil {
	return "", fmt.Errorf("read push tokens: %w", err)
}
```

## Outcome and limits

A skipped category or rejected device token can explain missing push. A successful provider call cannot demonstrate that a person saw the notification. Real FCM needs separate setup.

[push_usecase.go · L177–186](../../backend/internal/application/usecase/push_usecase.go#L177-L186)

```go
message := pushMessage(notification)
sent, transient := 0, 0
for _, device := range devices {
	err := d.sender.Send(ctx, device, message)
	switch {
	case err == nil:
		sent++
	case errors.Is(err, domain.ErrPushTokenRejected):
		if err := d.tokens.DeleteToken(ctx, device.Token); err != nil {
			return "", fmt.Errorf("forget rejected push token: %w", err)
```

## Check it

Compare the skipped result with the per-device loop. Check push_usecase_test.go using synthetic registrations.

[Read the local tests](../../backend/internal/application/usecase/push_usecase_test.go) for the scope of the assertions.

Related · [What can a customer download about themselves?](privacy-export.md)

---

Previous · [Can a paid order exist without a confirmation email?](order-email.md)

Next · [Can a guest open a shared product?](routing.md)
