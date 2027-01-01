# Can a late page overwrite a new search?

[README](../../README.md#learning-guides) · [Walkthrough](../concepts.md#guide-index) · Client behavior

A shopper changes filters while more rows load.

```mermaid
flowchart TD
    A["Load more"] --> B["Check current list"]
    B --> C["Append unseen IDs"]
    B -->|List changed| D["Ignore stale result"]
```

## Follow the implementation

The notifier blocks a concurrent append and checks whether the original loading state is still displayed.

[paged_list_notifier.dart · L22–33](../../frontend/lib/core/paging/paged_list_notifier.dart#L22-L33)

```dart
Future<void> loadMore() async {
  final current = state.value;
  if (current == null || !current.hasMore || current.loadingMore) return;
  final loading = current.withLoading(loadingMore: true, loadMoreFailed: false);
  state = AsyncData(loading);
  try {
    final next = await fetchPage(current.page + 1);
    if (_stillShowing(loading)) state = AsyncData(current.append(next, keyOf));
  } on Object {
    if (_stillShowing(loading)) {
      state = AsyncData(current.withLoading(loadingMore: false, loadMoreFailed: true));
    }
```

## Outcome and limits

Appending deduplicates by item key. Failure can preserve earlier items. Offset pages can still skip a moving item, so refresh the list for a new snapshot.

[paged_list.dart · L44–51](../../frontend/lib/core/paging/paged_list.dart#L44-L51)

```dart
PagedList<T> append(PagedList<T> next, Object Function(T item) keyOf) {
  final seen = {for (final item in items) keyOf(item)};
  return PagedList(
    [...items, ...next.items.where((item) => seen.add(keyOf(item)))],
    page: next.page,
    hasMore: next.hasMore,
    total: next.total,
  );
```

## Check it

Trace a replacement list through _stillShowing and a repeated ID through seen.add. Expect no stale append or second copy.

[Read the local tests](../../frontend/test/paged_list_test.dart) for the scope of the assertions.

Related · [Why does the catalog return fewer rows than an admin list?](catalog-pages.md)

---

Previous · [What if several app requests expire together?](dio.md)

Next · [How soon will a pending purchase update?](order-polling.md)
