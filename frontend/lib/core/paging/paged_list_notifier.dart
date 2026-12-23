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

  /// Re-fetches every page loaded so far, so a background refresh keeps the
  /// list as long as the user scrolled it. Keeps the current list on failure.
  Future<void> reloadLoadedPages() async {
    final current = state.value;
    if (current == null) return;
    try {
      PagedList<T> merged = await fetchPage(1);
      for (int page = 2; page <= current.page && merged.hasMore; page++) {
        merged = merged.append(await fetchPage(page), keyOf);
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
