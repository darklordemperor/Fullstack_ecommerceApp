/// How the catalog is ordered; [apiValue] is the API's `sort` value.
/// Relevance ranks a search by where its words appear; with no search the
/// server lists the newest first.
enum CatalogSort {
  relevance('relevance'),
  newest('newest'),
  priceAsc('price_asc'),
  priceDesc('price_desc'),
  rating('rating'),
  popular('popular');

  const CatalogSort(this.apiValue);

  final String apiValue;
}
