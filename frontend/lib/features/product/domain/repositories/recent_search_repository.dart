/// The searches made on this device, newest first. They never leave it.
abstract interface class RecentSearchRepository {
  Future<List<String>> load();
  Future<void> save(List<String> searches);
}
