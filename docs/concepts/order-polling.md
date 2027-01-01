# How soon will a pending purchase update?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

An open order page schedules another read after five seconds while payment is pending and 30 seconds for other active orders.

```mermaid
flowchart TD
    A["Read order"] --> B["Choose active delay"]
    B --> C["Refresh status and detail"]
    B -->|Inactive or disposed| D["Stop polling"]
```

## Follow the implementation

This is polling, a repeated read while the page still needs updates.

[order_provider.dart · L94–100](../../frontend/lib/features/order/presentation/providers/order_provider.dart#L94-L100)

```dart
Future<OrderModel> build(String id) async {
  ref
    ..watch(sessionEpochProvider)
    ..watch(reconnectEpochProvider);
  final order = await ref.read(orderRepositoryProvider).detail(id);
  // Closed while loading: a timer started now would outlive the provider.
  if (!ref.mounted) return order;
```

## Outcome and limits

The timer waits while the app is in the background or no visible page shows the order. Disposal cancels it. The mounted check avoids starting work after navigation. A timer cannot guarantee network completion or webhook arrival by the next refresh.

[order_provider.dart · L101–108](../../frontend/lib/features/order/presentation/providers/order_provider.dart#L101-L108)

```dart
  if (_isActive(order)) {
    ShownTimer(ref, Duration(seconds: _isUnpaid(order) ? 5 : 30), () {
      ref.invalidateSelf();
      ref.invalidate(customerCheckoutStatusProvider(id));
    });
  }
  return order;
}
```

## Check it

[Integration evidence · order_timeline_integration_test.go](../../backend/internal/app/order_timeline_integration_test.go)

Compare a pending payment with an inactive order. Check that the timer invalidates both detail and checkout status.

Related · [What if payment succeeds just before the hold expires?](expiry.md)

---

Previous · [Can a late page overwrite a new search?](paging.md)

Next · [How does a Thai product name display in English mode?](localization.md)
