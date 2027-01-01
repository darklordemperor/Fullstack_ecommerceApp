// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'home_banner_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(homeBannerRepository)
final homeBannerRepositoryProvider = HomeBannerRepositoryProvider._();

final class HomeBannerRepositoryProvider
    extends
        $FunctionalProvider<
          HomeBannerRepository,
          HomeBannerRepository,
          HomeBannerRepository
        >
    with $Provider<HomeBannerRepository> {
  HomeBannerRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'homeBannerRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeBannerRepositoryHash();

  @$internal
  @override
  $ProviderElement<HomeBannerRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  HomeBannerRepository create(Ref ref) {
    return homeBannerRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HomeBannerRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HomeBannerRepository>(value),
    );
  }
}

String _$homeBannerRepositoryHash() =>
    r'dcaf9cacd7b2d144b646e169a2802e9356ceb69b';

/// The home page's banners. Nothing waits for them, and the page shows none
/// when they do not load; pulling it to refresh asks again.

@ProviderFor(homeBanners)
final homeBannersProvider = HomeBannersProvider._();

/// The home page's banners. Nothing waits for them, and the page shows none
/// when they do not load; pulling it to refresh asks again.

final class HomeBannersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<HomeBanner>>,
          List<HomeBanner>,
          FutureOr<List<HomeBanner>>
        >
    with $FutureModifier<List<HomeBanner>>, $FutureProvider<List<HomeBanner>> {
  /// The home page's banners. Nothing waits for them, and the page shows none
  /// when they do not load; pulling it to refresh asks again.
  HomeBannersProvider._()
    : super(
        from: null,
        argument: null,
        retry: _noRetry,
        name: r'homeBannersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$homeBannersHash();

  @$internal
  @override
  $FutureProviderElement<List<HomeBanner>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<HomeBanner>> create(Ref ref) {
    return homeBanners(ref);
  }
}

String _$homeBannersHash() => r'58982423dff69823744a4d4a91475e245e8feb0e';
