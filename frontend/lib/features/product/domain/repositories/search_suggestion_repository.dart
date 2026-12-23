import 'package:ecommerce_frontend/features/product/domain/entities/search_option.dart';

/// Domain contract for completing a catalog search.
abstract interface class SearchSuggestionRepository {
  /// Products and shops whose name contains [text], best matches first.
  Future<List<SearchOption>> suggest(String text);
}
