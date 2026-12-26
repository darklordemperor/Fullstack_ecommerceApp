import 'package:ecommerce_frontend/core/paging/paged_list.dart';
import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

/// Load-more behaviour for an annotated async notifier of a [PagedList].
///
/// The notifier's `build` returns [firstPage]; screens call [loadMore] from
/// the end of the list. A rebuild (pull to refresh, invalidation after a
/// mutation, a session change) starts again from page 1.
mixin PagedListNotifierMixin<T> on AnyNotifier<AsyncValue<PagedList<T>>, PagedList<T>> {
  /// Fetches one page (1-based) from the repository.
  Future<PagedList<T>> fetchPage(int page);

  /// Identity of an item, used to drop repeats across pages.
  Object keyOf(T item);

  Future<PagedList<T>> firstPage() => fetchPage(1);

  /// Appends the next page. Does nothing while one is loading, when there is
  /// none, or before the first page has loaded. A failure keeps the loaded
  /// items and sets [PagedList.loadMoreFailed] so the screen can offer a retry.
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
    }
  }

  /// Re-fetches the pages up to the last item that is [stillChanging], at
  /// least the first, and keeps the items after them: a background refresh
  /// leaves the list as long as the user scrolled it. Keeps the current list
  /// on failure.
  Future<void> reloadLoadedPages({required bool Function(T item) stillChanging}) async {
    final current = state.value;
    if (current == null) return;
    try {
      PagedList<T> merged = await fetchPage(1);
      final lastChanging = current.items.lastIndexWhere(stillChanging);
      while (merged.page < current.page && merged.hasMore && merged.items.length <= lastChanging) {
        merged = merged.append(await fetchPage(merged.page + 1), keyOf);
      }
      if (merged.page < current.page && merged.hasMore) {
        final lastFresh = merged.items.isEmpty ? null : keyOf(merged.items.last);
        final reached = current.items.indexWhere((item) => keyOf(item) == lastFresh);
        final rest = PagedList(
          current.items.skip(reached + 1).toList(growable: false),
          page: current.page,
          hasMore: current.hasMore,
          total: merged.total,
        );
        merged = merged.append(rest, keyOf);
      }
      if (_stillShowing(current)) state = AsyncData(merged);
    } catch (error) {
      // A missed background refresh is retried on the next one.
      debugPrint('Background refresh failed: $error');
    }
  }

  /// False once the notifier was disposed or rebuilt while a fetch ran, so a
  /// late page never overwrites a newer list.
  bool _stillShowing(PagedList<T> expected) => ref.mounted && identical(state.value, expected);
}
