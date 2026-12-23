import 'package:ecommerce_frontend/features/product/domain/repositories/recent_search_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _recentSearchesKey = 'recent_searches';

/// Keeps the recent searches in SharedPreferences.
class RecentSearchRepositoryImpl implements RecentSearchRepository {
  @override
  Future<List<String>> load() async =>
      (await SharedPreferences.getInstance()).getStringList(_recentSearchesKey) ?? const [];

  @override
  Future<void> save(List<String> searches) async =>
      (await SharedPreferences.getInstance()).setStringList(_recentSearchesKey, searches);
}
