# Will repeated stock checks send duplicate alerts?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Catalog and seller tools

A shopper subscribes while a product is sold out.

```mermaid
flowchart TD
    A["Sold-out subscription"] --> B["Worker sees stock"]
    B --> C["Deduplicated notice"]
```

## Follow the implementation

A default 30-second sweep can detect any restoration, including released reservations.

[restock_alert_usecase.go · L63–70](../../backend/internal/application/usecase/restock_alert_usecase.go#L63-L70)

```go
	return nil, domain.ErrNotFound
}
if product.Stock > 0 {
	return nil, domain.ErrProductInStock
}
alert := &model.RestockAlert{
	UserID:       userID,
	ProductID:    productID,
```

## Outcome and limits

The delivery key includes the subscription cycle. Marking follows notification creation so repeated processing can reuse that key. A notification cannot hold the newly available stock.

[restock_alert_usecase.go · L143–156](../../backend/internal/application/usecase/restock_alert_usecase.go#L143-L156)

```go
notification := model.AppNotification{
	UserID: alert.UserID,
	Type:   model.NotificationTypeBackInStock,
	Title:  "Back in stock",
	Body:   fmt.Sprintf("%s is available again.", names[alert.ProductID]),
	Data:   map[string]string{"product_id": alert.ProductID.Hex()},
	DedupeKey: "back_in_stock:" + alert.ID.Hex() + ":" +
		strconv.FormatInt(alert.SubscribedAt.UnixNano(), 10),
}
itemCtx, done := u.work.Started(ctx, WorkerRestockNotification)
err := u.notifications.CreateMany(itemCtx, []model.AppNotification{notification})
if err == nil {
	err = u.alerts.MarkNotified(itemCtx, alert.ID, alert.SubscribedAt, u.now())
}
```

## Check it

Compare the positive-stock refusal with the later MarkNotified call. Look for the subscription timestamp in both the key and completion.

[Read the local tests](../../backend/internal/application/usecase/restock_alert_usecase_test.go) for the scope of the assertions.

Related · [Why is there an inbox item but no phone alert?](push.md)

---

Previous · [Can yesterday's spreadsheet undo today's sales?](inventory-file.md)

Next · [Can a shop vote for its own review?](review-votes.md)
