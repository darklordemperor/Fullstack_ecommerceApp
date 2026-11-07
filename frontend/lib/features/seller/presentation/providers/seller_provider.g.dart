// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'seller_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(sellerRepository)
final sellerRepositoryProvider = SellerRepositoryProvider._();

final class SellerRepositoryProvider
    extends $FunctionalProvider<SellerRepository, SellerRepository, SellerRepository>
    with $Provider<SellerRepository> {
  SellerRepositoryProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerRepositoryProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerRepositoryHash();

  @$internal
  @override
  $ProviderElement<SellerRepository> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  SellerRepository create(Ref ref) {
    return sellerRepository(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SellerRepository value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SellerRepository>(value),
    );
  }
}

String _$sellerRepositoryHash() => r'895d43ae31495eb1105eec088e899dce24d39065';

@ProviderFor(sellerStats)
final sellerStatsProvider = SellerStatsProvider._();

final class SellerStatsProvider extends $FunctionalProvider<AsyncValue<Map<String, dynamic>>,
        Map<String, dynamic>, FutureOr<Map<String, dynamic>>>
    with $FutureModifier<Map<String, dynamic>>, $FutureProvider<Map<String, dynamic>> {
  SellerStatsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerStatsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerStatsHash();

  @$internal
  @override
  $FutureProviderElement<Map<String, dynamic>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, dynamic>> create(Ref ref) {
    return sellerStats(ref);
  }
}

String _$sellerStatsHash() => r'f3ac12cafd3a9f274a5133cdc12741fca7be2652';

@ProviderFor(sellerAnalytics)
final sellerAnalyticsProvider = SellerAnalyticsProvider._();

final class SellerAnalyticsProvider extends $FunctionalProvider<AsyncValue<SellerAnalyticsModel>,
        SellerAnalyticsModel, FutureOr<SellerAnalyticsModel>>
    with $FutureModifier<SellerAnalyticsModel>, $FutureProvider<SellerAnalyticsModel> {
  SellerAnalyticsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerAnalyticsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerAnalyticsHash();

  @$internal
  @override
  $FutureProviderElement<SellerAnalyticsModel> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<SellerAnalyticsModel> create(Ref ref) {
    return sellerAnalytics(ref);
  }
}

String _$sellerAnalyticsHash() => r'ba9c887105d23d7fd4bb511ba96a72702dd6b619';

@ProviderFor(sellerProducts)
final sellerProductsProvider = SellerProductsProvider._();

final class SellerProductsProvider extends $FunctionalProvider<AsyncValue<List<ProductModel>>,
        List<ProductModel>, FutureOr<List<ProductModel>>>
    with $FutureModifier<List<ProductModel>>, $FutureProvider<List<ProductModel>> {
  SellerProductsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerProductsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerProductsHash();

  @$internal
  @override
  $FutureProviderElement<List<ProductModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<ProductModel>> create(Ref ref) {
    return sellerProducts(ref);
  }
}

String _$sellerProductsHash() => r'dc5da1769cacdb00bfc8e80a6ff8a370ce8ca1a0';

@ProviderFor(sellerOrders)
final sellerOrdersProvider = SellerOrdersProvider._();

final class SellerOrdersProvider extends $FunctionalProvider<AsyncValue<List<OrderModel>>,
        List<OrderModel>, FutureOr<List<OrderModel>>>
    with $FutureModifier<List<OrderModel>>, $FutureProvider<List<OrderModel>> {
  SellerOrdersProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerOrdersProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerOrdersHash();

  @$internal
  @override
  $FutureProviderElement<List<OrderModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<OrderModel>> create(Ref ref) {
    return sellerOrders(ref);
  }
}

String _$sellerOrdersHash() => r'9f2b1fd6783224d745058ea0aa6e725a25125521';

@ProviderFor(sellerCoupons)
final sellerCouponsProvider = SellerCouponsProvider._();

final class SellerCouponsProvider extends $FunctionalProvider<AsyncValue<List<SellerCouponModel>>,
        List<SellerCouponModel>, FutureOr<List<SellerCouponModel>>>
    with $FutureModifier<List<SellerCouponModel>>, $FutureProvider<List<SellerCouponModel>> {
  SellerCouponsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerCouponsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerCouponsHash();

  @$internal
  @override
  $FutureProviderElement<List<SellerCouponModel>> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<List<SellerCouponModel>> create(Ref ref) {
    return sellerCoupons(ref);
  }
}

String _$sellerCouponsHash() => r'80474ec1ce28f6dfbabc536412ed468930425ff2';

@ProviderFor(sellerInventoryMovements)
final sellerInventoryMovementsProvider = SellerInventoryMovementsProvider._();

final class SellerInventoryMovementsProvider extends $FunctionalProvider<
        AsyncValue<InventoryMovementPage>, InventoryMovementPage, FutureOr<InventoryMovementPage>>
    with $FutureModifier<InventoryMovementPage>, $FutureProvider<InventoryMovementPage> {
  SellerInventoryMovementsProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerInventoryMovementsProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerInventoryMovementsHash();

  @$internal
  @override
  $FutureProviderElement<InventoryMovementPage> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<InventoryMovementPage> create(Ref ref) {
    return sellerInventoryMovements(ref);
  }
}

String _$sellerInventoryMovementsHash() => r'1d6a2cc54a7b972ed2e64aa2aeefb5e7fe8c31c6';

@ProviderFor(SellerFulfillment)
final sellerFulfillmentProvider = SellerFulfillmentProvider._();

final class SellerFulfillmentProvider
    extends $NotifierProvider<SellerFulfillment, SellerFulfillmentState> {
  SellerFulfillmentProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerFulfillmentProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerFulfillmentHash();

  @$internal
  @override
  SellerFulfillment create() => SellerFulfillment();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SellerFulfillmentState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SellerFulfillmentState>(value),
    );
  }
}

String _$sellerFulfillmentHash() => r'8f847ee79a62321e5158641a3588826891109d86';

abstract class _$SellerFulfillment extends $Notifier<SellerFulfillmentState> {
  SellerFulfillmentState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SellerFulfillmentState, SellerFulfillmentState>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<SellerFulfillmentState, SellerFulfillmentState>,
        SellerFulfillmentState,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(SellerCouponMutation)
final sellerCouponMutationProvider = SellerCouponMutationProvider._();

final class SellerCouponMutationProvider
    extends $NotifierProvider<SellerCouponMutation, SellerCouponMutationState> {
  SellerCouponMutationProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'sellerCouponMutationProvider',
          isAutoDispose: false,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$sellerCouponMutationHash();

  @$internal
  @override
  SellerCouponMutation create() => SellerCouponMutation();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(SellerCouponMutationState value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<SellerCouponMutationState>(value),
    );
  }
}

String _$sellerCouponMutationHash() => r'18799820fb3426de6ea903edc59c287ba49414e0';

abstract class _$SellerCouponMutation extends $Notifier<SellerCouponMutationState> {
  SellerCouponMutationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref = this.ref as $Ref<SellerCouponMutationState, SellerCouponMutationState>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<SellerCouponMutationState, SellerCouponMutationState>,
        SellerCouponMutationState,
        Object?,
        Object?>;
    return element.handleCreate(ref, build);
  }
}
