# Why is an order visible after the payment sheet failed?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Payments and recovery

The API prepares payment only after the basket transaction.

```mermaid
flowchart TD
    A["Saved checkout"] --> B["Prepare payment"]
    B --> C["Session or closed"]
    B -->|Provider unavailable| D["Keep pending order"]
```

## Follow the implementation

The response includes order IDs, the remaining cart and payment details. A display failure can leave an unpaid purchase.

[cart_handler.go · L175–183](../../backend/internal/adapter/http/handler/cart_handler.go#L175-L183)

```go
payment, err := h.payments.Prepare(c.Request.Context(), c.MustGet("user_id").(model.ID), idempotencyKey)
if err != nil {
	respondError(c, err)
	return
}
c.JSON(http.StatusOK, gin.H{"data": gin.H{
	"checkout_id": payment.CheckoutID, "order_ids": payment.OrderIDs,
	"orders_created": count, "cart": cart, "payment": payment,
}, "message": "checkout prepared"})
```

## Outcome and limits

Failed or expired checkouts return a closed outcome. A paid replay returns its session even after the original deadline. Retry pending payment from the order before creating a new purchase.

[payment_usecase.go · L194–206](../../backend/internal/application/usecase/payment_usecase.go#L194-L206)

```go
switch checkout.PaymentStatus {
case model.PaymentStatusPending:
case model.PaymentStatusFailed:
	return nil, domain.ErrCheckoutClosed
default:
	// Paid while the client missed the answer: report that, never an
	// expiry, or the customer would buy the same things again.
	return u.session(checkout), nil
}
session, err := u.prepare(ctx, checkout)
switch {
case errors.Is(err, domain.ErrStockReservationExpired):
	return nil, domain.ErrCheckoutClosed
```

## Check it

Read the status switch in order. Confirm a paid replay exits before the expiry check.

[Integration evidence · checkout_retry_integration_test.go](../../backend/internal/app/checkout_retry_integration_test.go)

Related · [How soon will a pending purchase update?](order-polling.md)

---

Previous · [Will a past order be charged again immediately?](buy-again.md)

Next · [Can repeated provider callbacks pay twice?](webhooks.md)
