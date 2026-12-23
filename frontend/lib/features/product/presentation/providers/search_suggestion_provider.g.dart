// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'search_suggestion_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(searchSuggestionRepository)
final searchSuggestionRepositoryProvider =
    SearchSuggestionRepositoryProvider._();

final class SearchSuggestionRepositoryProvider
    extends
        $FunctionalProvider<
          SearchSuggestionRepository,
          SearchSuggestionRepository,
          SearchSuggestionRepository
        >
    with $Provider<SearchSuggestionRepository> {
  SearchSuggestionRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'searchSuggestionRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$searchSuggestionRepositoryHash();

  @$internal
  @override
  $ProviderElement<SearchSuggestionRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  SearchSuggestionRepository create(Ref ref) {
    return searchSuggestionRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SearchSuggestionRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SearchSuggestionRepository>(value),
    );
  }
}

String _$searchSuggestionRepositoryHash() =>
    r'64921fa0e4c0a1d9ec0d34cb06e6aedbf9ddf060';

@ProviderFor(recentSearchRepository)
final recentSearchRepositoryProvider = RecentSearchRepositoryProvider._();

final class RecentSearchRepositoryProvider
    extends
        $FunctionalProvider<
          RecentSearchRepository,
          RecentSearchRepository,
          RecentSearchRepository
        >
    with $Provider<RecentSearchRepository> {
  RecentSearchRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentSearchRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentSearchRepositoryHash();

  @$internal
  @override
  $ProviderElement<RecentSearchRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  RecentSearchRepository create(Ref ref) {
    return recentSearchRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(RecentSearchRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<RecentSearchRepository>(value),
    );
  }
}

String _$recentSearchRepositoryHash() =>
    r'78be07aebc620b51bf2feb6d3dd53fa1ec43b6b4';

/// The last searches on this device, newest first. Signing out forgets them.

@ProviderFor(RecentSearches)
final recentSearchesProvider = RecentSearchesProvider._();

/// The last searches on this device, newest first. Signing out forgets them.
final class RecentSearchesProvider
    extends $AsyncNotifierProvider<RecentSearches, List<String>> {
  /// The last searches on this device, newest first. Signing out forgets them.
  RecentSearchesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'recentSearchesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$recentSearchesHash();

  @$internal
  @override
  RecentSearches create() => RecentSearches();
}

String _$recentSearchesHash() => r'c5c278817791e8c658c1584ee3f54a526f244257';

/// The last searches on this device, newest first. Signing out forgets them.

abstract class _$RecentSearches extends $AsyncNotifier<List<String>> {
  FutureOr<List<String>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<String>>, List<String>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<List<String>>, List<String>>,
              AsyncValue<List<String>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
