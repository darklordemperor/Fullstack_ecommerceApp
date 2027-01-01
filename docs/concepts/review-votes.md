# Can a shop vote for its own review?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A buyer marks another customer's review helpful.

```mermaid
flowchart TD
    A["Check author and shop"] --> B["Write vote and count"]
    B --> C["Public helpful total"]
    A -->|Author or shop| D["Forbid vote"]
```

## Follow the implementation

The author and product seller are excluded. The vote and displayed counter change together.

[review_vote_usecase.go · L33–43](../../backend/internal/application/usecase/review_vote_usecase.go#L33-L43)

```go
if review == nil {
	return domain.ErrNotFound
}
if review.CustomerID == userID || review.SellerID == userID {
	return domain.ErrOwnReviewVote
}
return u.tx.WithinTransaction(ctx, func(txCtx context.Context) error {
	return u.votes.Add(txCtx, &model.ReviewVote{
		ReviewID: reviewID, ProductID: review.ProductID, UserID: userID, CreatedAt: time.Now().UTC(),
	})
})
```

## Outcome and limits

Migration 38 gives each account one vote per review. The public list is shared, so personal selections come from a separate authenticated request. A unique index alone cannot maintain the displayed total.

[migrate_review_votes.go · L31–39](../../backend/internal/adapter/mongodb/db/migrate_review_votes.go#L31-L39)

```go
if _, err := db.Collection("review_votes").Indexes().CreateMany(ctx, []mongo.IndexModel{
	{
		Keys:    bson.D{{Key: "review_id", Value: 1}, {Key: "user_id", Value: 1}},
		Options: options.Index().SetName("review_vote_once").SetUnique(true),
	},
	{
		Keys:    bson.D{{Key: "user_id", Value: 1}, {Key: "product_id", Value: 1}},
		Options: options.Index().SetName("review_vote_user_product"),
	},
```

## Check it

[Integration evidence · review_vote_integration_test.go](../../backend/internal/app/review_vote_integration_test.go)

Compare the unique index fields with the use-case inputs. Check the transaction surrounding the counter change.

Related · [What stops two starting replicas applying the same upgrade?](migrations.md)

---

Previous · [Will repeated stock checks send duplicate alerts?](restock-alerts.md)

Next · [Will editing a shop reply notify the buyer again?](review-replies.md)
