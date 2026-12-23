/// The pages of a server list loaded so far.
///
/// Paged API lists answer `{"data": [...], "meta": {"page", "has_next", ...}}`;
/// [items] holds every loaded page in order and [page] is the last one.
class PagedList<T> {
  const PagedList(
    this.items, {
    this.page = 1,
    this.hasMore = false,
    this.total = 0,
    this.loadingMore = false,
    this.loadMoreFailed = false,
  });

  final List<T> items;

  /// The last page loaded (1-based).
  final int page;

  /// Whether the server has another page after [page].
  final bool hasMore;

  /// Records in the whole list, as the server last reported.
  final int total;

  /// A next page is being fetched.
  final bool loadingMore;

  /// The last attempt to fetch the next page failed; [items] are unchanged.
  final bool loadMoreFailed;

  /// The same records with another loading state.
  PagedList<T> withLoading({bool? loadingMore, bool? loadMoreFailed}) => PagedList(
    items,
    page: page,
    hasMore: hasMore,
    total: total,
    loadingMore: loadingMore ?? this.loadingMore,
    loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
  );

  /// Adds the [next] page. Lists are newest first, so a record created since
  /// the previous page shifts older ones forward; [keyOf] drops those repeats.
  PagedList<T> append(PagedList<T> next, Object Function(T item) keyOf) {
    final seen = {for (final item in items) keyOf(item)};
    return PagedList(
      [...items, ...next.items.where((item) => seen.add(keyOf(item)))],
      page: next.page,
      hasMore: next.hasMore,
      total: next.total,
    );
  }
}
