// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'offline_cache.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(offlineCache)
final offlineCacheProvider = OfflineCacheProvider._();

final class OfflineCacheProvider
    extends $FunctionalProvider<OfflineCache, OfflineCache, OfflineCache>
    with $Provider<OfflineCache> {
  OfflineCacheProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'offlineCacheProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$offlineCacheHash();

  @$internal
  @override
  $ProviderElement<OfflineCache> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  OfflineCache create(Ref ref) {
    return offlineCache(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(OfflineCache value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<OfflineCache>(value),
    );
  }
}

String _$offlineCacheHash() => r'2e12c3fe7bc80780b39db8fc64708fb68b00f40f';
