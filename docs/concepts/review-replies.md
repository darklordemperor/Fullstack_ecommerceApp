# Will editing a shop reply notify the buyer again?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A seller answers feedback and later corrects a typo.

```mermaid
flowchart TD
    A["Shop ownership"] --> B["Save one reply"]
    B --> C["Notify on first reply"]
    B -->|Existing reply| D["Update without first alert"]
```

## Follow the implementation

The workflow validates the reply and restricts it to the shop that owns the product.

[review_reply_usecase.go · L73–82](../../backend/internal/application/usecase/review_reply_usecase.go#L73-L82)

```go
if !lengthWithin(text, model.ReviewReplyMinLength, model.ReviewReplyMaxLength) {
	return domain.ErrInvalidReviewReply
}
review, err := u.reviews.FindReview(ctx, reviewID)
if err != nil {
	return err
}
if review == nil || review.SellerID != sellerID {
	return domain.ErrNotFound
}
```

## Outcome and limits

Only the first reply triggers the notification attempt. A delivery error can leave the public reply saved. Another seller sees a missing review rather than private ownership detail.

[review_reply_usecase.go · L86–97](../../backend/internal/application/usecase/review_reply_usecase.go#L86-L97)

```go
	}
	if !saved {
		return domain.ErrNotFound
	}
	if review.SellerReply == "" {
		// Best effort: the reply stays when the notification cannot be written.
		if err := u.notify(ctx, *review, text); err != nil {
			slog.WarnContext(ctx, "review reply notification failed", "review_id", reviewID.Hex(), "error", err)
		}
	}
	return nil
}
```

## Check it

[Integration evidence · review_reply_integration_test.go](../../backend/internal/app/review_reply_integration_test.go)

Check the condition around notify and the handling of its error. Compare with the edit path.

Related · [Can a user report somebody else's private chat?](moderation.md)

---

Previous · [Can a shop vote for its own review?](review-votes.md)

Next · [Can a user report somebody else's private chat?](moderation.md)
