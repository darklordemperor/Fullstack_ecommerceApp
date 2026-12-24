/// Domain contract for a seller's low-stock limits.
abstract interface class StockAlertRepository {
  /// The limit of each watched product, by product id.
  Future<Map<String, int>> limits();

  /// Tells the seller once a product has [limit] units or fewer.
  Future<void> watch(String productId, int limit);
  Future<void> stopWatching(String productId);
}
