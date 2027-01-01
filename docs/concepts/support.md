# Can another customer continue my support ticket?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A customer adds a message to an existing support request.

```mermaid
flowchart TD
    A["Find ticket"] --> B["Check owner"]
    B --> C["Append if open"]
    A -->|Already closed| D["No message appended"]
```

## Follow the implementation

The service verifies ownership before passing the body to the shared reply path.

[support_usecase.go · L78–87](../../backend/internal/application/usecase/support_usecase.go#L78-L87)

```go
func (u *SupportUsecase) CustomerReply(
	ctx context.Context,
	customerID, ticketID model.ID,
	body string,
) error {
	if _, err := u.ownTicket(ctx, customerID, ticketID); err != nil {
		return err
	}
	return u.addMessage(ctx, ticketID, customerID, "customer", body)
}
```

## Outcome and limits

A missing ticket and a foreign ticket have distinct errors. The repository also checks closed state at write time, so an administrator closing a ticket can prevent a late reply.

[support_repo.go · L130–140](../../backend/internal/adapter/mongodb/repository/support_repo.go#L130-L140)

```go
) (bool, error) {
	result, err := r.collection.UpdateOne(
		ctx,
		bson.M{"_id": ticketID, "status": bson.M{"$ne": model.TicketStatusClosed}},
		bson.M{
			"$push": bson.M{"messages": message},
			"$set":  bson.M{"updated_at": time.Now().UTC()},
		},
	)
	return result.MatchedCount == 1, err
}
```

## Check it

Trace the foreign-customer return before addMessage and inspect the status predicate in the update.

[Read the local tests](../../backend/internal/app/support_photo_integration_test.go) for the scope of the assertions.

Related · [How can support identify a failed request?](api-errors.md)

---

Previous · [Can I keep asking a shop the same public question?](product-questions.md)

Next · [What does a product photo store in MongoDB?](media.md)
