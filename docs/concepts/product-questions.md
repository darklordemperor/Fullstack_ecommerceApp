# Can I keep asking a shop the same public question?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A buyer can ask public product questions.

```mermaid
flowchart TD
    A["Signed-in asker"] --> B["Check ownership and open count"]
    B --> C["Shop answer"]
    A -->|Three still open| D["Refuse another"]
```

## Follow the implementation

The workflow refuses the selling account and checks for three outstanding questions from the same buyer on that product.

[product_question_usecase.go · L67–76](../../backend/internal/application/usecase/product_question_usecase.go#L67-L76)

```go
if product.SellerID == customerID {
	return nil, domain.ErrOwnProductQuestion
}
open, err := u.questions.CountOpenByAsker(ctx, customerID, productID)
if err != nil {
	return nil, err
}
if open >= model.MaxOpenQuestionsPerProduct {
	return nil, domain.ErrTooManyOpenQuestions
}
```

## Outcome and limits

Only the relevant shop can answer. A failed scoped update can look like a missing question. The count check alone does not prove behavior under simultaneous submissions.

[product_question_usecase.go · L115–124](../../backend/internal/application/usecase/product_question_usecase.go#L115-L124)

```go
if !lengthWithin(text, model.ProductAnswerMinLength, model.ProductAnswerMaxLength) {
	return nil, domain.ErrInvalidQuestion
}
answered, err := u.questions.Answer(ctx, questionID, sellerID, text, u.now())
if err != nil {
	return nil, err
}
if !answered {
	return nil, domain.ErrNotFound
}
```

## Check it

Compare a count of two and three. Inspect the seller identifier passed to the answer operation and the following notification.

[Read the local tests](../../backend/internal/application/usecase/product_question_usecase_test.go) for the scope of the assertions.

Related · [Can any signed-in user edit a shop?](permissions.md)

---

Previous · [Does sorting by stars remove poorly rated products?](rating-filter.md)

Next · [Can another customer continue my support ticket?](support.md)
