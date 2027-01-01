# What if several app requests expire together?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

The Flutter network interceptor coordinates eligible 401 responses.

```mermaid
flowchart TD
    A["Unauthorized response"] --> B["Share refresh future"]
    B --> C["Retry or sign out"]
    B -->|Refresh fails| D["End session"]
```

## Follow the implementation

A future represents an unfinished refresh. Concurrent callers on this interceptor wait for the same operation.

[dio_provider.dart · L301–317](../../frontend/lib/core/network/dio_provider.dart#L301-L317)

```dart
  handler.next(err);
  return;
}

final outcome = await _refreshOnce();
if (outcome != .refreshed) {
  // No answer to the refresh is no refusal: the session stays.
  if (outcome == .refused) onUnauthorized();
  handler.next(err);
  return;
}

try {
  final token = await tokens.readToken();
  // Signed out while the refresh ran: keep the original 401.
  if (token == null) {
    handler.next(err);
```

## Outcome and limits

The shared future is released when work finishes. The retry checks session state and uses a separate client for refresh to avoid recursion. This coordination does not extend to a second device.

[dio_provider.dart · L330–338](../../frontend/lib/core/network/dio_provider.dart#L330-L338)

```dart
Future<_RefreshOutcome> _refreshOnce() => _refreshing ??= _refreshAndRelease();

Future<_RefreshOutcome> _refreshAndRelease() async {
  try {
    return await _performRefresh();
  } finally {
    _refreshing = null;
  }
}
```

## Check it

Run `flutter test --no-pub test/dio_provider_test.dart` in frontend. Inspect the failure and retry branches before assuming every 401 is safe to repeat.

[Read the local tests](../../frontend/test/dio_provider_test.dart) for the scope of the assertions.

Related · [Why can a repeated refresh sign me out?](refresh.md)

---

Previous · [Can a guest open a shared product?](routing.md)

Next · [Can a late page overwrite a new search?](paging.md)
