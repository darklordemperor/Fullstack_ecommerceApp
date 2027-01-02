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

/// Tells the server how often banners are on screen and tapped. A banner counts
/// as shown once until the app starts again or another account signs in. Numbers
/// that cannot be sent are dropped: nothing waits for them.

@ProviderFor(BannerViews)
final bannerViewsProvider = BannerViewsProvider._();

/// Tells the server how often banners are on screen and tapped. A banner counts
/// as shown once until the app starts again or another account signs in. Numbers
/// that cannot be sent are dropped: nothing waits for them.
final class BannerViewsProvider extends $NotifierProvider<BannerViews, void> {
  /// Tells the server how often banners are on screen and tapped. A banner counts
  /// as shown once until the app starts again or another account signs in. Numbers
  /// that cannot be sent are dropped: nothing waits for them.
  BannerViewsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'bannerViewsProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$bannerViewsHash();

  @$internal
  @override
  BannerViews create() => BannerViews();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(void value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<void>(value),
    );
  }
}

String _$bannerViewsHash() => r'309795dc02ce5c5ec0a59cddd4a8be209bd12d5c';

/// Tells the server how often banners are on screen and tapped. A banner counts
/// as shown once until the app starts again or another account signs in. Numbers
/// that cannot be sent are dropped: nothing waits for them.

abstract class _$BannerViews extends $Notifier<void> {
  void build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<void, void>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<void, void>,
              void,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
