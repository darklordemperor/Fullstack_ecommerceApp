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
    extends
        $FunctionalProvider<
          SellerRepository,
          SellerRepository,
          SellerRepository
        >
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

final class SellerStatsProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, dynamic>>,
          Map<String, dynamic>,
          FutureOr<Map<String, dynamic>>
        >
    with
        $FutureModifier<Map<String, dynamic>>,
        $FutureProvider<Map<String, dynamic>> {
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
  $FutureProviderElement<Map<String, dynamic>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, dynamic>> create(Ref ref) {
    return sellerStats(ref);
  }
}

String _$sellerStatsHash() => r'f3ac12cafd3a9f274a5133cdc12741fca7be2652';

@ProviderFor(sellerAnalytics)
final sellerAnalyticsProvider = SellerAnalyticsProvider._();

final class SellerAnalyticsProvider
    extends
        $FunctionalProvider<
          AsyncValue<SellerAnalyticsModel>,
          SellerAnalyticsModel,
          FutureOr<SellerAnalyticsModel>
        >
    with
        $FutureModifier<SellerAnalyticsModel>,
        $FutureProvider<SellerAnalyticsModel> {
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
  $FutureProviderElement<SellerAnalyticsModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<SellerAnalyticsModel> create(Ref ref) {
    return sellerAnalytics(ref);
  }
}

String _$sellerAnalyticsHash() => r'ba9c887105d23d7fd4bb511ba96a72702dd6b619';

/// Carriers whose parcels are followed automatically; the server decides.

@ProviderFor(parcelCarriers)
final parcelCarriersProvider = ParcelCarriersProvider._();

/// Carriers whose parcels are followed automatically; the server decides.

final class ParcelCarriersProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<String>>,
          List<String>,
          FutureOr<List<String>>
        >
    with $FutureModifier<List<String>>, $FutureProvider<List<String>> {
  /// Carriers whose parcels are followed automatically; the server decides.
  ParcelCarriersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'parcelCarriersProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$parcelCarriersHash();

  @$internal
  @override
  $FutureProviderElement<List<String>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<String>> create(Ref ref) {
    return parcelCarriers(ref);
  }
}

String _$parcelCarriersHash() => r'9bceaed1130986f2a4989c9422e8bd44e1012ea7';

/// The signed-in seller's products, a page at a time.

@ProviderFor(SellerProducts)
final sellerProductsProvider = SellerProductsProvider._();

/// The signed-in seller's products, a page at a time.
final class SellerProductsProvider
    extends $AsyncNotifierProvider<SellerProducts, PagedList<ProductModel>> {
  /// The signed-in seller's products, a page at a time.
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
  SellerProducts create() => SellerProducts();
}

String _$sellerProductsHash() => r'bcee1ff3585f5d9bb9770ad242d335e27fef6bca';

/// The signed-in seller's products, a page at a time.

abstract class _$SellerProducts
    extends $AsyncNotifier<PagedList<ProductModel>> {
  FutureOr<PagedList<ProductModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<ProductModel>>,
              PagedList<ProductModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<ProductModel>>,
                PagedList<ProductModel>
              >,
              AsyncValue<PagedList<ProductModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// Orders for the signed-in seller's shop, a page at a time. Leaving them
/// forgets the search, so nobody comes back to a list that looks incomplete.

@ProviderFor(SellerOrders)
final sellerOrdersProvider = SellerOrdersProvider._();

/// Orders for the signed-in seller's shop, a page at a time. Leaving them
/// forgets the search, so nobody comes back to a list that looks incomplete.
final class SellerOrdersProvider
    extends $AsyncNotifierProvider<SellerOrders, PagedList<OrderModel>> {
  /// Orders for the signed-in seller's shop, a page at a time. Leaving them
  /// forgets the search, so nobody comes back to a list that looks incomplete.
  SellerOrdersProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerOrdersProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerOrdersHash();

  @$internal
  @override
  SellerOrders create() => SellerOrders();
}

String _$sellerOrdersHash() => r'00a81c571b6e39a585abd249b12bb9b4b536a5df';

/// Orders for the signed-in seller's shop, a page at a time. Leaving them
/// forgets the search, so nobody comes back to a list that looks incomplete.

abstract class _$SellerOrders extends $AsyncNotifier<PagedList<OrderModel>> {
  FutureOr<PagedList<OrderModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<AsyncValue<PagedList<OrderModel>>, PagedList<OrderModel>>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<OrderModel>>,
                PagedList<OrderModel>
              >,
              AsyncValue<PagedList<OrderModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// About how long the shop's products last, the first to run out first.

@ProviderFor(SellerStockForecast)
final sellerStockForecastProvider = SellerStockForecastProvider._();

/// About how long the shop's products last, the first to run out first.
final class SellerStockForecastProvider
    extends
        $AsyncNotifierProvider<
          SellerStockForecast,
          PagedList<StockForecastModel>
        > {
  /// About how long the shop's products last, the first to run out first.
  SellerStockForecastProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerStockForecastProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerStockForecastHash();

  @$internal
  @override
  SellerStockForecast create() => SellerStockForecast();
}

String _$sellerStockForecastHash() =>
    r'4c883bba655093d0dbe515d869ec4ef2e7200d09';

/// About how long the shop's products last, the first to run out first.

abstract class _$SellerStockForecast
    extends $AsyncNotifier<PagedList<StockForecastModel>> {
  FutureOr<PagedList<StockForecastModel>> build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref
            as $Ref<
              AsyncValue<PagedList<StockForecastModel>>,
              PagedList<StockForecastModel>
            >;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<
                AsyncValue<PagedList<StockForecastModel>>,
                PagedList<StockForecastModel>
              >,
              AsyncValue<PagedList<StockForecastModel>>,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

@ProviderFor(sellerCoupons)
final sellerCouponsProvider = SellerCouponsProvider._();

final class SellerCouponsProvider
    extends
        $FunctionalProvider<
          AsyncValue<List<SellerCouponModel>>,
          List<SellerCouponModel>,
          FutureOr<List<SellerCouponModel>>
        >
    with
        $FutureModifier<List<SellerCouponModel>>,
        $FutureProvider<List<SellerCouponModel>> {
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
  $FutureProviderElement<List<SellerCouponModel>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<List<SellerCouponModel>> create(Ref ref) {
    return sellerCoupons(ref);
  }
}

String _$sellerCouponsHash() => r'80474ec1ce28f6dfbabc536412ed468930425ff2';

/// Customers waiting for each sold-out product, by product id. Reads the
/// first page, the most wanted products, which is what the product list
/// marks; a product left out has no badge.

@ProviderFor(sellerRestockWaiting)
final sellerRestockWaitingProvider = SellerRestockWaitingProvider._();

/// Customers waiting for each sold-out product, by product id. Reads the
/// first page, the most wanted products, which is what the product list
/// marks; a product left out has no badge.

final class SellerRestockWaitingProvider
    extends
        $FunctionalProvider<
          AsyncValue<Map<String, int>>,
          Map<String, int>,
          FutureOr<Map<String, int>>
        >
    with $FutureModifier<Map<String, int>>, $FutureProvider<Map<String, int>> {
  /// Customers waiting for each sold-out product, by product id. Reads the
  /// first page, the most wanted products, which is what the product list
  /// marks; a product left out has no badge.
  SellerRestockWaitingProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'sellerRestockWaitingProvider',
        isAutoDispose: false,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$sellerRestockWaitingHash();

  @$internal
  @override
  $FutureProviderElement<Map<String, int>> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<Map<String, int>> create(Ref ref) {
    return sellerRestockWaiting(ref);
  }
}

String _$sellerRestockWaitingHash() =>
    r'987a7dea56f275198429109ed4472ec51f77ee96';

@ProviderFor(sellerInventoryMovements)
final sellerInventoryMovementsProvider = SellerInventoryMovementsProvider._();

final class SellerInventoryMovementsProvider
    extends
        $FunctionalProvider<
          AsyncValue<InventoryMovementPage>,
          InventoryMovementPage,
          FutureOr<InventoryMovementPage>
        >
    with
        $FutureModifier<InventoryMovementPage>,
        $FutureProvider<InventoryMovementPage> {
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
  $FutureProviderElement<InventoryMovementPage> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<InventoryMovementPage> create(Ref ref) {
    return sellerInventoryMovements(ref);
  }
}

String _$sellerInventoryMovementsHash() =>
    r'1d6a2cc54a7b972ed2e64aa2aeefb5e7fe8c31c6';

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

String _$sellerFulfillmentHash() => r'8d251a7267e720f6a2fc4500343815f9079732b2';

abstract class _$SellerFulfillment extends $Notifier<SellerFulfillmentState> {
  SellerFulfillmentState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<SellerFulfillmentState, SellerFulfillmentState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SellerFulfillmentState, SellerFulfillmentState>,
              SellerFulfillmentState,
              Object?,
              Object?
            >;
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

String _$sellerCouponMutationHash() =>
    r'c83c10af9253b9b1ea0c773e05a0b9a2ed0194b9';

abstract class _$SellerCouponMutation
    extends $Notifier<SellerCouponMutationState> {
  SellerCouponMutationState build();
  @$mustCallSuper
  @override
  WhenComplete runBuild() {
    final ref =
        this.ref as $Ref<SellerCouponMutationState, SellerCouponMutationState>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<SellerCouponMutationState, SellerCouponMutationState>,
              SellerCouponMutationState,
              Object?,
              Object?
            >;
    return element.handleCreate(ref, build);
  }
}

/// The seller's own product for the edit form; a hidden one opens too.

@ProviderFor(ownProduct)
final ownProductProvider = OwnProductFamily._();

/// The seller's own product for the edit form; a hidden one opens too.

final class OwnProductProvider
    extends
        $FunctionalProvider<
          AsyncValue<ProductModel>,
          ProductModel,
          FutureOr<ProductModel>
        >
    with $FutureModifier<ProductModel>, $FutureProvider<ProductModel> {
  /// The seller's own product for the edit form; a hidden one opens too.
  OwnProductProvider._({
    required OwnProductFamily super.from,
    required String super.argument,
  }) : super(
         retry: null,
         name: r'ownProductProvider',
         isAutoDispose: true,
         dependencies: null,
         $allTransitiveDependencies: null,
       );

  @override
  String debugGetCreateSourceHash() => _$ownProductHash();

  @override
  String toString() {
    return r'ownProductProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  $FutureProviderElement<ProductModel> $createElement(
    $ProviderPointer pointer,
  ) => $FutureProviderElement(pointer);

  @override
  FutureOr<ProductModel> create(Ref ref) {
    final argument = this.argument as String;
    return ownProduct(ref, argument);
  }

  @override
  bool operator ==(Object other) {
    return other is OwnProductProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$ownProductHash() => r'239ebcb749c628bff063dc93e1bc23e9afca86c4';

/// The seller's own product for the edit form; a hidden one opens too.

final class OwnProductFamily extends $Family
    with $FunctionalFamilyOverride<FutureOr<ProductModel>, String> {
  OwnProductFamily._()
    : super(
        retry: null,
        name: r'ownProductProvider',
        dependencies: null,
        $allTransitiveDependencies: null,
        isAutoDispose: true,
      );

  /// The seller's own product for the edit form; a hidden one opens too.

  OwnProductProvider call(String id) =>
      OwnProductProvider._(argument: id, from: this);

  @override
  String toString() => r'ownProductProvider';
}
