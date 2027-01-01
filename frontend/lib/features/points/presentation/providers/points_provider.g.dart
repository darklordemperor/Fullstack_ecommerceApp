// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'points_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(pointsRepository)
final pointsRepositoryProvider = PointsRepositoryProvider._();

final class PointsRepositoryProvider
    extends
        $FunctionalProvider<
          PointsRepository,
          PointsRepository,
          PointsRepository
        >
    with $Provider<PointsRepository> {
  PointsRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pointsRepositoryProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pointsRepositoryHash();

  @$internal
  @override
  $ProviderElement<PointsRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  PointsRepository create(Ref ref) {
    return pointsRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(PointsRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<PointsRepository>(value),
    );
  }
}

String _$pointsRepositoryHash() => r'cc830ea7a93871e3d1872acf03842f5906be94a8';

/// The signed-in customer's points.

@ProviderFor(pointsWallet)
final pointsWalletProvider = PointsWalletProvider._();

/// The signed-in customer's points.

final class PointsWalletProvider
    extends
        $FunctionalProvider<
          AsyncValue<PointsWallet>,
          PointsWallet,
          FutureOr<PointsWallet>
        >
    with $FutureModifier<PointsWallet>, $FutureProvider<PointsWallet> {
  /// The signed-in customer's points.
  PointsWalletProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'pointsWalletProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$pointsWalletHash();

  @$internal
  @override
  $FutureProviderElement<PointsWallet> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<PointsWallet> create(Ref ref) {
    return pointsWallet(ref);
  }
}

String _$pointsWalletHash() => r'9c4d1216e4c95793541f7fcb6e36e02f72858de9';

/// Whether the checkout on screen is to spend points.

@ProviderFor(SpendPoints)
final spendPointsProvider = SpendPointsProvider._();

/// Whether the checkout on screen is to spend points.
final class SpendPointsProvider extends $NotifierProvider<SpendPoints, bool> {
  /// Whether the checkout on screen is to spend points.
  SpendPointsProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'spendPointsProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$spendPointsHash();

  @$internal
  @override
  SpendPoints create() => SpendPoints();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$spendPointsHash() => r'c9bd8d2e02c16985bc7289ed70c7d8a1112569fd';

/// Whether the checkout on screen is to spend points.

abstract class _$SpendPoints extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
