# Why is the receipt button unavailable?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Payments and recovery

A customer wants proof of a paid order.

```mermaid
flowchart TD
    A["Owner lookup"] --> B["Payment eligibility"]
    B --> C["Private PDF"]
    B -->|Payment pending| D["Receipt unavailable"]
```

## Follow the implementation

The API reads the owner's stored order, checks receipt eligibility and renders the requested language, including Thai glyph shaping.

[receipt_usecase.go · L38–49](../../backend/internal/application/usecase/receipt_usecase.go#L38-L49)

```go
order, err := u.orders.FindByCustomerAndID(ctx, customerID, orderID)
if err != nil {
	return nil, err
}
if order == nil {
	return nil, domain.ErrNotFound
}
if !order.HasReceipt() {
	return nil, domain.ErrReceiptUnavailable
}
content, err := u.renderer.RenderReceipt(model.Receipt{Order: *order, Language: language, IssuedAt: u.now()})
if err != nil {
```

## Outcome and limits

An unpaid purchase has no receipt. A refunded sale retains one. The private no-store response contains personal order information and is explicitly a receipt, not a tax invoice.

[receipt_handler.go · L51–57](../../backend/internal/adapter/http/handler/receipt_handler.go#L51-L57)

```go
// sendDocument answers a file to save. Receipts, slips and order files carry
// delivery addresses: never keep them in shared caches.
func sendDocument(c *gin.Context, document *model.ReceiptDocument) {
	c.Header("Content-Disposition", `attachment; filename="`+document.Filename+`"`)
	c.Header("Cache-Control", "private, no-store")
	c.Data(http.StatusOK, document.ContentType, document.Content)
}
```

## Check it

Compare a pending order with a refunded one in receipt_usecase_test.go and check the response cache header.

[Read the local tests](../../backend/internal/application/usecase/receipt_usecase_test.go) for the scope of the assertions.

Related · [How does a Thai product name display in English mode?](localization.md)

---

Previous · [Why is the sold count behind a paid order?](sales-projection.md)

Next · [Who marks a parcel delivered?](parcel-tracking.md)
