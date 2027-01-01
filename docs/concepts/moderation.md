# Can a user report somebody else's private chat?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A buyer flags an offensive shop message.

```mermaid
flowchart TD
    A["Reported message"] --> B["Check participation"]
    B --> C["Accept or conceal"]
    A -->|Outsider| D["Return missing resource"]
```

## Follow the implementation

The report resolves a specific message and verifies that the reporter participates in that chat.

[content_report_usecase.go · L73–77](../../backend/internal/application/usecase/content_report_usecase.go#L73-L77)

```go
case model.ReportTargetChatMessage:
	authorID, productID, err = u.chatMessageAuthor(ctx, reporterID, targetID)
	if err != nil {
		return nil, err
	}
```

## Outcome and limits

Outsiders receive a missing-resource response. Reporting your own content is refused. A report queues review, and an administrator can remove the reported body without disclosing the rest of the conversation.

[content_report_usecase.go · L131–145](../../backend/internal/application/usecase/content_report_usecase.go#L131-L145)

```go
message, err := u.chats.FindMessage(ctx, messageID)
if err != nil {
	return "", "", err
}
if message == nil || message.Removed {
	return "", "", domain.ErrNotFound
}
conversation, err := u.chats.FindConversation(ctx, message.ConversationID)
if err != nil {
	return "", "", err
}
if conversation == nil || (conversation.CustomerID != reporterID && conversation.SellerID != reporterID) {
	return "", "", domain.ErrNotFound
}
var productID model.ID
```

## Check it

[Integration evidence · content_report_integration_test.go](../../backend/internal/app/content_report_integration_test.go)

Follow the conversation lookup from the message ID and the reporter check before saving a report.

Related · [What remains after a moderator removes a chat message?](audit.md)

---

Previous · [Will editing a shop reply notify the buyer again?](review-replies.md)

Next · [Does sorting by stars remove poorly rated products?](rating-filter.md)
