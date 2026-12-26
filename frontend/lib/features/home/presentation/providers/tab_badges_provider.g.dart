// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tab_badges_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(tabBadgeRepository)
final tabBadgeRepositoryProvider = TabBadgeRepositoryProvider._();

final class TabBadgeRepositoryProvider
    extends
        $FunctionalProvider<
          TabBadgeRepository,
          TabBadgeRepository,
          TabBadgeRepository
        >
    with $Provider<TabBadgeRepository> {
  TabBadgeRepositoryProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tabBadgeRepositoryProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tabBadgeRepositoryHash();

  @$internal
  @override
  $ProviderElement<TabBadgeRepository> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  TabBadgeRepository create(Ref ref) {
    return tabBadgeRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TabBadgeRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TabBadgeRepository>(value),
    );
  }
}

String _$tabBadgeRepositoryHash() =>
    r'3d3eb904af5c1968af7b8d80da28faabdf881b70';

/// The numbers on the tab bar. They come from one small request, so that the
/// app starts without the cart and the notifications; once those are loaded
/// they tell their own number.

@ProviderFor(TabBadges)
final tabBadgesProvider = TabBadgesProvider._();

/// The numbers on the tab bar. They come from one small request, so that the
/// app starts without the cart and the notifications; once those are loaded
/// they tell their own number.
final class TabBadgesProvider
    extends $NotifierProvider<TabBadges, TabBadgeCounts> {
  /// The numbers on the tab bar. They come from one small request, so that the
  /// app starts without the cart and the notifications; once those are loaded
  /// they tell their own number.
  TabBadgesProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'tabBadgesProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$tabBadgesHash();

  @$internal
  @override
  TabBadges create() => TabBadges();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(TabBadgeCounts value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<TabBadgeCounts>(value),
    );
  }
}

String _$tabBadgesHash() => r'6db349615fae5499352ee441b4cd7a250f6e4652';

/// The numbers on the tab bar. They come from one small request, so that the
/// app starts without the cart and the notifications; once those are loaded
/// they tell their own number.

abstract class _$TabBadges extends $Notifier<TabBadgeCounts> {
  TabBadgeCounts build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<TabBadgeCounts, TabBadgeCounts>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<TabBadgeCounts, TabBadgeCounts>,
              TabBadgeCounts,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
