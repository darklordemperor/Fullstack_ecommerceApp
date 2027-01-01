# Did a timeout create two orders?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Checkout and stock

A retry key identifies one attempt.

```mermaid
flowchart TD
    A["Same selection"] --> B["Customer and key lookup"]
    B --> C["Replay or conflict"]
    B -->|Fingerprint differs| D["Reject key reuse"]
```

## Follow the implementation

Flutter keeps a key per selection in memory and replaces it on checkout_closed. The server also compares a fingerprint of the intended purchase, including an explicit address.

[cart_provider.dart · L353–361](../../frontend/lib/features/cart/presentation/providers/cart_provider.dart#L353-L361)

```dart
final key = _pendingCheckoutKeys.putIfAbsent(fingerprint, _newIdempotencyKey);
try {
  return await send(key);
} on DioException catch (error) {
  final data = error.response?.data;
  if (data is! Map || data['code'] != 'checkout_closed') rethrow;
  // The earlier order was cancelled or expired and can never be paid:
  // this is a new purchase.
  return await send(_pendingCheckoutKeys[fingerprint] = _newIdempotencyKey());
```

## Outcome and limits

A changed request under the same key conflicts. A matching one reuses the stored result. After a process restart inspect orders before initiating a fresh attempt because the client map is volatile.

[cart_checkout.go · L454–461](../../backend/internal/application/usecase/cart_checkout.go#L454-L461)

```go
request, err := u.checkouts.Find(ctx, userID, key)
if err != nil || request == nil {
	return request, err
}
if request.Fingerprint != fingerprint {
	return nil, domain.ErrIdempotencyConflict
}
return request, nil
```

## Check it

Run `go test ./internal/application/usecase -run TestCheckout` in backend. Expect replay and changed-address cases to pass with doubles.

[Read the local tests](../../frontend/test/cart_provider_test.dart) for the scope of the assertions.

Related · [What must a checkout client send?](api-contract.md)

---

Previous · [What does a second tap on Checkout do?](checkout-state.md)

Next · [Why did one basket produce two orders?](order-splitting.md)
