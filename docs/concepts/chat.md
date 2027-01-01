# Why does the shop get just one notification for several messages?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Messaging and delivery

A customer sends three messages before the seller reads them.

```mermaid
flowchart TD
    A["Participant and block checks"] --> B["Commit message"]
    B --> C["Notify first unread"]
    A -->|Transaction fails| D["Do not publish"]
```

## Follow the implementation

The server checks participation, blocking and the optional product, then saves each message transactionally.

[chat_usecase.go · L164–177](../../backend/internal/application/usecase/chat_usecase.go#L164-L177)

```go
conversation, side, err := u.participant(ctx, userID, conversationID)
if err != nil {
	return nil, err
}
if conversation.BlockedBy != "" {
	return nil, domain.ErrChatBlocked
}
productID, err := u.productFor(ctx, req.ProductID, conversation.SellerID)
if err != nil {
	return nil, err
}
return u.post(ctx, conversation, &model.ChatMessage{
	SenderID: userID, SenderSide: side, Body: body, ProductID: productID,
})
```

## Outcome and limits

After commit it broadcasts a change. Only an unread count of one triggers a best-effort notification. A notification failure leaves the original message readable. A customer's message may then get the shop's automatic answer.

[chat_usecase.go · L357–372](../../backend/internal/application/usecase/chat_usecase.go#L357-L372)

```go
err := u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
	var err error
	unread, err = u.chats.AddMessage(txCtx, message, chatPreview(message.Body))
	return err
})
if err != nil {
	return nil, err
}
u.publish(ctx, conversation.ID)
if unread == 1 {
	u.notifyRecipient(ctx, conversation, message)
}
if message.SenderSide == model.ChatSideCustomer {
	u.answerWhileAway(ctx, conversation)
}
return message, nil
```

## Check it

[Integration evidence · chat_integration_test.go](../../backend/internal/app/chat_integration_test.go)

Trace unread values one and two through the condition. Check that publication follows the transaction error return.

Related · [Can a user report somebody else's private chat?](moderation.md)

---

Previous · [What remains after a moderator removes a chat message?](audit.md)

Next · [How does an open chat catch up after losing Wi-Fi?](live-chat.md)
