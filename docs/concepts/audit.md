# What remains after a moderator removes a chat message?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A moderator reviews one reported message.

```mermaid
flowchart TD
    A["Reason and audit"] --> B["Remove and resolve"]
    B --> C["Refresh open chat"]
    B -->|Mutation failed| D["No change broadcast"]
```

## Follow the implementation

The mutation associates the operator action with the message and reason. The chat keeps a removed placeholder.

[admin_moderation_usecase.go · L197–209](../../backend/internal/application/usecase/admin_moderation_usecase.go#L197-L209)

```go
err = u.auditMutation(
	ctx, actor, "chat_message.removed", model.ReportTargetChatMessage, messageID,
	map[string]string{
		"conversation_id": conversation.ID.Hex(), "sender_side": message.SenderSide, "reason": reason,
	},
	func(writeCtx context.Context) error {
		removed, err := u.moderation.Chats.RemoveMessage(writeCtx, messageID)
		if err != nil {
			return err
		}
		if !removed {
			return domain.ErrNotFound
		}
```

## Outcome and limits

Successful removal resolves reports, creates author feedback and publishes a contentless change. Failure does not broadcast success. The audit record is sensitive operational data.

[admin_moderation_usecase.go · L210–226](../../backend/internal/application/usecase/admin_moderation_usecase.go#L210-L226)

```go
		if u.moderation.Reports != nil {
			if _, err := u.moderation.Reports.Resolve(writeCtx, model.ReportTargetChatMessage, messageID,
				model.ReportStatusActioned, actor.ID, time.Now().UTC()); err != nil {
				return err
			}
		}
		return u.notifyChatMessageRemoved(writeCtx, message, conversation, reason)
	},
)
if err == nil && message.Photo != nil && u.moderation.PhotoFiles != nil {
	u.moderation.PhotoFiles.DeletePrivatePhotos(ctx, []string{message.Photo.URL})
}
if err == nil && u.moderation.ChatEvents != nil {
	// Open chats replace the message with the removed placeholder.
	u.moderation.ChatEvents.Publish(ctx, conversation.ID)
}
return err
```

## Check it

[Integration evidence · chat_moderation_integration_test.go](../../backend/internal/app/chat_moderation_integration_test.go)

Check the write context inside auditMutation and the success condition before publishing to chat.

Related · [How does an open chat catch up after losing Wi-Fi?](live-chat.md)

---

Previous · [What does a product photo store in MongoDB?](media.md)

Next · [Why does the shop get just one notification for several messages?](chat.md)
