// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'marketplace_share.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(marketplaceLinkBuilder)
final marketplaceLinkBuilderProvider = MarketplaceLinkBuilderProvider._();

final class MarketplaceLinkBuilderProvider
    extends
        $FunctionalProvider<
          MarketplaceLinkBuilder,
          MarketplaceLinkBuilder,
          MarketplaceLinkBuilder
        >
    with $Provider<MarketplaceLinkBuilder> {
  MarketplaceLinkBuilderProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'marketplaceLinkBuilderProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$marketplaceLinkBuilderHash();

  @$internal
  @override
  $ProviderElement<MarketplaceLinkBuilder> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MarketplaceLinkBuilder create(Ref ref) {
    return marketplaceLinkBuilder(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MarketplaceLinkBuilder value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MarketplaceLinkBuilder>(value),
    );
  }
}

String _$marketplaceLinkBuilderHash() =>
    r'e96ca33ef222f6483372f65badb490723e96aa15';

@ProviderFor(marketplaceShareGateway)
final marketplaceShareGatewayProvider = MarketplaceShareGatewayProvider._();

final class MarketplaceShareGatewayProvider
    extends
        $FunctionalProvider<
          MarketplaceShareGateway,
          MarketplaceShareGateway,
          MarketplaceShareGateway
        >
    with $Provider<MarketplaceShareGateway> {
  MarketplaceShareGatewayProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'marketplaceShareGatewayProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$marketplaceShareGatewayHash();

  @$internal
  @override
  $ProviderElement<MarketplaceShareGateway> $createElement(
    $ProviderPointer pointer,
  ) => $ProviderElement(pointer);

  @override
  MarketplaceShareGateway create(Ref ref) {
    return marketplaceShareGateway(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(MarketplaceShareGateway value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<MarketplaceShareGateway>(value),
    );
  }
}

String _$marketplaceShareGatewayHash() =>
    r'dc918158c3cc6bc687d880643e5c0bdca3df675f';

@ProviderFor(MarketplaceShareController)
final marketplaceShareControllerProvider =
    MarketplaceShareControllerProvider._();

final class MarketplaceShareControllerProvider
    extends $NotifierProvider<MarketplaceShareController, AsyncValue<void>> {
  MarketplaceShareControllerProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'marketplaceShareControllerProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$marketplaceShareControllerHash();

  @$internal
  @override
  MarketplaceShareController create() => MarketplaceShareController();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(AsyncValue<void> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<AsyncValue<void>>(value),
    );
  }
}

String _$marketplaceShareControllerHash() =>
    r'7e4bea9ecc1291ddf7cb9a7bb2ae6d5b834bdd86';

abstract class _$MarketplaceShareController
    extends $Notifier<AsyncValue<void>> {
  AsyncValue<void> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<AsyncValue<void>, AsyncValue<void>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<AsyncValue<void>, AsyncValue<void>>,
              AsyncValue<void>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}
