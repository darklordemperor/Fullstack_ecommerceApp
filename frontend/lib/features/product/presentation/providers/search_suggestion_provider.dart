import 'dart:async';

import 'package:ecommerce_frontend/core/network/dio_provider.dart';
import 'package:ecommerce_frontend/features/auth/presentation/providers/auth_provider.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/recent_search_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/data/repositories/search_suggestion_repository_impl.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/recent_search_repository.dart';
import 'package:ecommerce_frontend/features/product/domain/repositories/search_suggestion_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'search_suggestion_provider.g.dart';

@riverpod
SearchSuggestionRepository searchSuggestionRepository(Ref ref) =>
    SearchSuggestionRepositoryImpl(ref.watch(dioProvider));

@Riverpod(keepAlive: true)
RecentSearchRepository recentSearchRepository(Ref ref) => RecentSearchRepositoryImpl();

/// The last searches on this device, newest first. Signing out forgets them.
@Riverpod(keepAlive: true)
class RecentSearches extends _$RecentSearches {
  static const maxKept = 8;

  @override
  Future<List<String>> build() {
    ref.listen(authProvider.select((state) => state.user?.id), (previous, next) {
      if (previous != null && next != previous) unawaited(clear());
    });
    return ref.read(recentSearchRepositoryProvider).load();
  }

  Future<void> add(String text) async {
    if (text.isEmpty) return;
    final others = (await future).where((search) => search.toLowerCase() != text.toLowerCase());
    await _store([text, ...others.take(maxKept - 1)]);
  }

  Future<void> clear() => _store(const []);

  Future<void> _store(List<String> searches) async {
    state = AsyncData(searches);
    try {
      await ref.read(recentSearchRepositoryProvider).save(searches);
    } catch (error) {
      // Losing the history is no reason to disturb a search.
      debugPrint('Recent searches not saved: $error');
    }
  }
}
