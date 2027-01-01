# Can a paid order exist without a confirmation email?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Messaging and delivery

An order update queues email work.

```mermaid
flowchart TD
    A["Stored notification"] --> B["Verified address and preference"]
    B --> C["Send and record"]
    B -->|Opted out| D["Skip delivery"]
```

## Follow the implementation

The worker checks the current verified address and the order email preference before sending. The default sweep is five seconds and messages age out after a day.

[order_email_usecase.go · L120–142](../../backend/internal/application/usecase/order_email_usecase.go#L120-L142)

```go
user, err := d.users.FindByID(ctx, notification.UserID)
if err != nil {
	return nil, fmt.Errorf("read order email customer: %w", err)
}
if user == nil || user.DeletedAt != nil || !user.EmailVerified {
	return nil, nil
}
if notification.Type == model.NotificationTypeEmailChanged {
	message := emailChangedMessage(notification)
	return &message, nil
}
// About the account's safety, so the order email switch does not cover it.
if notification.Type == model.NotificationTypeNewSignIn {
	message := signInEmailMessage(user.Email, notification)
	return &message, nil
}
prefs, err := d.preferences.Get(ctx, notification.UserID)
if err != nil {
	return nil, fmt.Errorf("read order email preference: %w", err)
}
if !prefs.OrderEmails {
	return nil, nil
}
```

## Outcome and limits

A customer can opt out without changing the order. Notices about a changed email address or a new sign-in are sent either way, because they protect the account. A crash after external delivery but before recording success can repeat an email. The development logger provides no proof of SMTP delivery.

[order_email_usecase.go · L89–98](../../backend/internal/application/usecase/order_email_usecase.go#L89-L98)

```go
if message != nil {
	state = model.PushStateSent
	sendCtx, cancel := context.WithTimeout(ctx, orderEmailTimeout)
	sendErr := d.sender.Send(sendCtx, *message)
	cancel()
	if sendErr != nil {
		slog.WarnContext(ctx, "order email failed", "notification_id", notification.ID.Hex(),
			"attempt", notification.EmailAttempts, "error", sendErr)
		if notification.EmailAttempts < orderEmailMaxAttempts {
			retryAt := now.Add(time.Duration(notification.EmailAttempts) * orderEmailLease)
```

## Check it

[Verification source · order_email_test.go](../../backend/internal/application/usecase/order_email_test.go)

Trace the early returns and the send result. Compare the order_email_test.go fixture with a disabled preference.

Related · [How does a Thai product name display in English mode?](localization.md)

---

Previous · [What happens when a notification keeps failing?](dead-letters.md)

Next · [Why is there an inbox item but no phone alert?](push.md)
