# What does a second tap on Checkout do?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

The Flutter controller marks the form busy before delegating to the cart provider.

```mermaid
flowchart TD
    A["Tap"] --> B["Submission flag"]
    B --> C["Completion or error"]
    B -->|Already submitting| D["Ignore additional tap"]
```

## Follow the implementation

Riverpod exposes that state to the screen so a repeated tap during submission returns early.

[checkout_flow_provider.dart · L64–71](../../frontend/lib/features/checkout/presentation/providers/checkout_flow_provider.dart#L64-L71)

```dart
if (state.isSubmitting) return;
state = state.copyWith(isSubmitting: true, clearError: true, clearCompletion: true);
try {
  final result = await ref
      .read(cartProvider.notifier)
      .checkout(
        lines,
        couponCode: couponCode,
```

## Outcome and limits

Success increments a serial and records identifiers. An exception can still carry order IDs. A local flag disappears when state is rebuilt, so the server also needs a retry key.

[checkout_flow_provider.dart · L84–98](../../frontend/lib/features/checkout/presentation/providers/checkout_flow_provider.dart#L84-L98)

```dart
  state = state.copyWith(
    isSubmitting: false,
    successSerial: state.successSerial + 1,
    checkoutId: result.checkoutId,
    orderIds: result.orderIds,
  );
} catch (error) {
  final failedCheckout = error is CheckoutAttemptException ? error.result : null;
  if (!ref.mounted) return;
  state = state.copyWith(
    isSubmitting: false,
    error: error is CheckoutAttemptException ? error.cause : error,
    errorSerial: state.errorSerial + 1,
    checkoutId: failedCheckout?.checkoutId,
    orderIds: failedCheckout?.orderIds,
```

## Check it

[Test coverage · cart_provider_test.dart](../../frontend/test/cart_provider_test.dart)

Follow both state assignments. Check that a failed payment with a result preserves the checkout ID for recovery.

Related · [Why is an order visible after the payment sheet failed?](payment-preparation.md)

---

Previous · [How can support identify a failed request?](api-errors.md)

Next · [Did a timeout create two orders?](idempotency.md)
