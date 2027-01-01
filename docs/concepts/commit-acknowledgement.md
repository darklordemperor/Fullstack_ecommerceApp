# When may the next buyer proceed?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

A popular product would otherwise remain queued during the durability wait.

```mermaid
flowchart TD
    A["Primary commit"] --> B["Release local turn"]
    B --> C["Wait for majority"]
    C -->|Wait fails| D["Resolve uncertainty by key"]
```

## Follow the implementation

The checkout transaction first commits on the primary and invokes the release callback.

[transaction.go · L60–66](../../backend/internal/adapter/mongodb/repository/transaction.go#L60-L66)

```go
_, err = session.WithTransaction(ctx, func(txCtx context.Context) (interface{}, error) {
	return nil, fn(txCtx)
}, options.Transaction().SetWriteConcern(writeconcern.W1()))
if err != nil {
	return err
}
applied()
```

## Outcome and limits

The second commit call waits for majority acknowledgement under a separate timeout. A lost acknowledgement leaves uncertainty even after the turn has passed. Retain the same key.

[transaction.go · L67–72](../../backend/internal/adapter/mongodb/repository/transaction.go#L67-L72)

```go
// Committing again changes nothing: the driver sends it with the majority
// write concern, so it answers once the transaction is stored. Like the
// first commit it does not stop when the customer hangs up.
storedCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), storedTimeout)
defer cancel()
return session.CommitTransaction(storedCtx)
```

## Check it

[Integration evidence · checkout_retry_integration_test.go](../../backend/internal/app/checkout_retry_integration_test.go)

Compare the position of applied with the second commit. Check that the latter uses a context detached from client cancellation.

Related · [Did a timeout create two orders?](idempotency.md)

---

Previous · [Can two carts lock the same products in opposite order?](product-turns.md)

Next · [Why reject a price of 10.005 baht?](money.md)
