# Can a shop put the same return back twice?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Fulfillment and accounting

A seller receives two units back.

```mermaid
flowchart TD
    A["Received refund return"] --> B["Mark once"]
    B --> C["Restore inventory and ledger"]
    B -->|Already marked| D["Refuse repeated restoration"]
```

## Follow the implementation

Restocking is a separate action for a received refund return. An exchange uses the returned item against the replacement.

[return_usecase.go · L402–408](../../backend/internal/application/usecase/return_usecase.go#L402-L408)

```go
if request.RestockedAt != nil {
	return nil, domain.ErrAlreadyRestocked
}
if u.restock == nil || request.Kind != model.ReturnKindRefund ||
	request.Status != model.ReturnStatusRefundRequested {
	return nil, domain.ErrRestockUnavailable
}
```

## Outcome and limits

The conditional mark, restoration and inventory movement share a transaction. A second attempt hits already_restocked. A partial return restores only the selected quantities.

[return_usecase.go · L426–433](../../backend/internal/application/usecase/return_usecase.go#L426-L433)

```go
marked, err := u.returns.MarkRestocked(txCtx, request.ID, now)
if err != nil {
	return err
}
if !marked {
	return domain.ErrAlreadyRestocked
}
return u.restock.putBack(txCtx, lines, "return_restocked", now)
```

## Check it

Follow MarkRestocked before the movement append. Check the error branch when another request already won.

[Read the local tests](../../backend/internal/application/usecase/return_usecase_test.go) for the scope of the assertions.

Related · [Who gets the last unit?](stock-guard.md)

---

Previous · [How much comes back for one returned item?](returns.md)

Next · [What if the refund confirmation never arrives?](refund-reconciliation.md)
